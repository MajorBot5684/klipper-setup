#!/bin/bash
# Software Installation Script
# Installs and configures Klipper ecosystem components

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Load configuration and utilities
source "${ROOT_DIR}/config.env"
source "${ROOT_DIR}/lib/utils.sh"

# ============================================================================
# SYSTEM DEPENDENCIES
# ============================================================================

install_system_dependencies() {
    print_header "Installing System Dependencies"
    
    if [[ "$INSTALL_DEPENDENCIES" != "true" ]]; then
        log_info "Dependency installation disabled, skipping..."
        return 0
    fi
    
    log_info "Updating package lists..."
    if [[ "$UPDATE_SYSTEM_PACKAGES" == "true" ]]; then
        sudo apt-get update || die "Failed to update package lists"
    fi
    
    log_info "Installing required packages..."
    
    sudo apt-get install -y \
        git \
        python3 \
        python3-pip \
        python3-dev \
        python3-venv \
        python3-virtualenv \
        build-essential \
        libncurses-dev \
        libffi-dev \
        libssl-dev \
        libusb-1.0-0-dev \
        libnewt-dev \
        pkg-config \
        avrdude \
        gcc-avr \
        binutils-avr \
        avr-libc \
        stm32flash \
        dfu-util \
        liblmdb-dev \
        libopenjp2-7 \
        libsodium23 \
        python3-libgpiod \
        curl \
        wget \
        gzip \
        tar \
        unzip \
        virtualenv \
        python3-numpy \
        python3-matplotlib \
        libopenblas-dev \
        libopenblas-dev \
        fonts-freefont-ttf \
        nginx \
        || die "Failed to install system dependencies"
    
    log_success "System dependencies installed"
}

# ============================================================================
# KALICO (KLIPPER FORK) INSTALLATION
# ============================================================================

install_kalico() {
    if [[ "$INSTALL_KALICO" != "true" ]]; then
        log_info "Kalico installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Kalico"
    
    # Stop existing service
    stop_service "klipper"
    stop_service "kalico"
    
    # Clone or update repository
    git_clone_or_update "$KALICO_REPO" "$KALICO_DIR" "$KALICO_BRANCH"
    
    # Create virtual environment
    log_info "Creating Python virtual environment..."
    cd "$KALICO_DIR"
    
    if [[ ! -d "klippy-env" ]]; then
        python3 -m venv klippy-env || die "Failed to create virtual environment"
    fi
    
    # Install Python dependencies
    log_info "Installing Python dependencies..."
    klippy-env/bin/pip install --upgrade pip
    klippy-env/bin/pip install -r scripts/klippy-requirements.txt || die "Failed to install Python requirements"
    
    # Install system service
    log_info "Installing Kalico systemd service..."
    
    if [[ ! -f "/etc/systemd/system/klipper.service" ]] && [[ ! -f "/etc/systemd/system/kalico.service" ]]; then
        # Create service file
        sudo bash -c "cat > /etc/systemd/system/klipper.service" <<EOF
[Unit]
Description=Kalico 3D Printer Firmware
Documentation=https://www.klipper3d.org/
After=network-online.target
Wants=udev.target

[Install]
WantedBy=multi-user.target

[Service]
Type=simple
User=$KLIPPER_USER
RemainAfterExit=yes
ExecStart=${KALICO_DIR}/klippy-env/bin/python ${KALICO_DIR}/klippy/klippy.py ${CONFIG_DIR}/printer.cfg -l ${LOGS_DIR}/klippy.log -a ${COMMS_DIR}/klippy.sock
Restart=always
RestartSec=10
EOF
        
        sudo systemctl daemon-reload
        enable_service "klipper"
    else
        log_info "Klipper/Kalico service already exists, updating paths if needed..."
        # Update existing service
        sudo sed -i "s|ExecStart=.*|ExecStart=${KALICO_DIR}/klippy-env/bin/python ${KALICO_DIR}/klippy/klippy.py ${CONFIG_DIR}/printer.cfg -l ${LOGS_DIR}/klippy.log -a ${COMMS_DIR}/klippy.sock|g" \
            /etc/systemd/system/klipper.service 2>/dev/null || \
        sudo sed -i "s|ExecStart=.*|ExecStart=${KALICO_DIR}/klippy-env/bin/python ${KALICO_DIR}/klippy/klippy.py ${CONFIG_DIR}/printer.cfg -l ${LOGS_DIR}/klippy.log -a ${COMMS_DIR}/klippy.sock|g" \
            /etc/systemd/system/kalico.service 2>/dev/null || true
        
        sudo systemctl daemon-reload
    fi
    
    log_success "Kalico installation complete"
}

# ============================================================================
# MOONRAKER INSTALLATION
# ============================================================================

install_moonraker() {
    if [[ "$INSTALL_MOONRAKER" != "true" ]]; then
        log_info "Moonraker installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Moonraker"
    
    # Stop existing service
    stop_service "moonraker"
    
    # Clone or update repository
    git_clone_or_update "$MOONRAKER_REPO" "$MOONRAKER_DIR" "$MOONRAKER_BRANCH"
    
    # Create virtual environment
    log_info "Creating Python virtual environment..."
    cd "$MOONRAKER_DIR"
    
    if [[ ! -d "moonraker-env" ]]; then
        python3 -m venv moonraker-env || die "Failed to create virtual environment"
    fi
    
    # Install Python dependencies
    log_info "Installing Python dependencies..."
    moonraker-env/bin/pip install --upgrade pip
    moonraker-env/bin/pip install -r scripts/moonraker-requirements.txt || die "Failed to install Python requirements"
    
    # Run polkit setup if available
    if [[ -f "scripts/set-policykit-rules.sh" ]]; then
        log_info "Setting up PolicyKit rules..."
        bash scripts/set-policykit-rules.sh || log_warning "PolicyKit setup failed (non-critical)"
    fi
    
    # Create default moonraker.conf if it doesn't exist
    if [[ ! -f "${CONFIG_DIR}/moonraker.conf" ]]; then
        log_info "Creating default moonraker.conf..."
        cat > "${CONFIG_DIR}/moonraker.conf" <<'EOF'
[server]
host: 0.0.0.0
port: 7125
klippy_uds_address: /home/cantainer/printer_data/comms/klippy.sock

[file_manager]
enable_object_processing: True

[authorization]
trusted_clients:
    10.0.0.0/8
    127.0.0.0/8
    169.254.0.0/16
    172.16.0.0/12
    192.168.0.0/16
    FE80::/10
    ::1/128
cors_domains:
    *.lan
    *.local
    *://localhost
    *://localhost:*
    *://my.mainsail.xyz
    *://app.fluidd.xyz

[octoprint_compat]

[history]

[update_manager]
channel: dev
refresh_interval: 168

[update_manager mainsail]
type: web
channel: stable
repo: moggieuk/mainsail
path: ~/mainsail

[update_manager mainsail-config]
type: git_repo
primary_branch: master
path: ~/mainsail-config
origin: https://github.com/mainsail-crew/mainsail-config.git
managed_services: klipper

[update_manager happy-hare]
type: git_repo
path: ~/Happy-Hare
origin: https://github.com/moggieuk/Happy-Hare.git
primary_branch: main
install_script: install.sh
managed_services: klipper
EOF
    fi
    
    # Install system service
    log_info "Installing Moonraker systemd service..."
    
    if [[ ! -f "/etc/systemd/system/moonraker.service" ]]; then
        sudo bash -c "cat > /etc/systemd/system/moonraker.service" <<EOF
[Unit]
Description=Moonraker API Server for Klipper
Documentation=https://moonraker.readthedocs.io/
After=network-online.target
Wants=klipper.service

[Install]
WantedBy=multi-user.target

[Service]
Type=simple
User=$KLIPPER_USER
SupplementaryGroups=moonraker-admin
RemainAfterExit=yes
ExecStart=${MOONRAKER_DIR}/moonraker-env/bin/python ${MOONRAKER_DIR}/moonraker/moonraker.py -d ${PRINTER_DATA_DIR}
Restart=always
RestartSec=10
EOF
        
        sudo systemctl daemon-reload
        enable_service "moonraker"
    else
        log_info "Moonraker service already exists, updating paths..."
        sudo sed -i "s|ExecStart=.*|ExecStart=${MOONRAKER_DIR}/moonraker-env/bin/python ${MOONRAKER_DIR}/moonraker/moonraker.py -d ${PRINTER_DATA_DIR}|g" \
            /etc/systemd/system/moonraker.service
        sudo systemctl daemon-reload
    fi
    
    # Create moonraker-admin group if it doesn't exist
    if ! getent group moonraker-admin >/dev/null; then
        log_info "Creating moonraker-admin group..."
        sudo groupadd moonraker-admin
        sudo usermod -aG moonraker-admin "$KLIPPER_USER"
    fi
    
    log_success "Moonraker installation complete"
}

# ============================================================================
# MAINSAIL INSTALLATION
# ============================================================================

install_mainsail() {
    if [[ "$INSTALL_MAINSAIL" != "true" ]]; then
        log_info "Mainsail installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Mainsail (Happy Hare Fork)"
    
    log_info "Using Happy Hare Mainsail fork with enhanced MMU support"
    
    # Create mainsail directory
    mkdir -p "$MAINSAIL_DIR"
    
    # Download latest release
    log_info "Downloading latest Mainsail release..."
    
    # Get latest release URL
    local latest_url=$(curl -s https://api.github.com/repos/mainsail-crew/mainsail/releases/latest | \
        grep "browser_download_url.*mainsail.zip" | \
        cut -d '"' -f 4)
    
    if [[ -z "$latest_url" ]]; then
        die "Failed to get Mainsail download URL"
    fi
    
    # Download and extract
    cd "$MAINSAIL_DIR"
    wget -O mainsail.zip "$latest_url" || die "Failed to download Mainsail"
    unzip -o mainsail.zip || die "Failed to extract Mainsail"
    rm mainsail.zip
    
    # Configure nginx
    log_info "Configuring nginx..."
    
    # Create nginx config
    sudo bash -c "cat > /etc/nginx/sites-available/mainsail" <<EOF
upstream apiserver {
    ip_hash;
    server 127.0.0.1:7125;
}

upstream mjpgstreamer1 {
    ip_hash;
    server 127.0.0.1:8080;
}

upstream mjpgstreamer2 {
    ip_hash;
    server 127.0.0.1:8081;
}

upstream mjpgstreamer3 {
    ip_hash;
    server 127.0.0.1:8082;
}

upstream mjpgstreamer4 {
    ip_hash;
    server 127.0.0.1:8083;
}

map \$http_upgrade \$connection_upgrade {
    default upgrade;
    '' close;
}

server {
    listen 80 default_server;
    listen [::]:80 default_server;

    access_log /var/log/nginx/mainsail-access.log;
    error_log /var/log/nginx/mainsail-error.log;

    gzip on;
    gzip_vary on;
    gzip_proxied any;
    gzip_proxied expired no-cache no-store private auth;
    gzip_comp_level 4;
    gzip_buffers 16 8k;
    gzip_http_version 1.1;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/x-javascript application/json application/xml;

    root ${MAINSAIL_DIR};
    index index.html;
    server_name _;

    client_max_body_size 0;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location = /index.html {
        add_header Cache-Control "no-store, no-cache, must-revalidate";
    }

    location /websocket {
        proxy_pass http://apiserver/websocket;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$connection_upgrade;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_read_timeout 86400;
    }

    location ~ ^/(printer|api|access|machine|server)/ {
        proxy_pass http://apiserver\$request_uri;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Scheme \$scheme;
    }

    location /webcam/ {
        proxy_pass http://mjpgstreamer1/;
    }

    location /webcam2/ {
        proxy_pass http://mjpgstreamer2/;
    }

    location /webcam3/ {
        proxy_pass http://mjpgstreamer3/;
    }

    location /webcam4/ {
        proxy_pass http://mjpgstreamer4/;
    }
}
EOF
    
    # Enable nginx site
    if [[ ! -L "/etc/nginx/sites-enabled/mainsail" ]]; then
        sudo ln -sf /etc/nginx/sites-available/mainsail /etc/nginx/sites-enabled/mainsail
    fi
    
    # Remove default site if it exists
    if [[ -L "/etc/nginx/sites-enabled/default" ]]; then
        sudo rm /etc/nginx/sites-enabled/default
    fi
    
    # Test nginx configuration
    sudo nginx -t || die "Nginx configuration test failed"
    
    # Reload nginx
    sudo systemctl reload nginx || die "Failed to reload nginx"
    
    log_success "Mainsail installation complete"
}

# ============================================================================
# HAPPY HARE INSTALLATION
# ============================================================================

install_happy_hare() {
    if [[ "$INSTALL_HAPPY_HARE" != "true" ]]; then
        log_info "Happy Hare installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Happy Hare (MMU Software)"
    
    # Clone or update repository
    git_clone_or_update "$HAPPY_HARE_REPO" "$HAPPY_HARE_DIR" "$HAPPY_HARE_BRANCH"
    
    # Run Happy Hare installer interactively
    log_info "Starting Happy Hare interactive installation..."
    log_info "Please answer the prompts to configure your MMU"
    echo ""
    
    cd "$HAPPY_HARE_DIR"
    
    # Run the installer
    if [[ -f "install.sh" ]]; then
        bash install.sh -k "${KALICO_DIR}" || log_warning "Happy Hare installation had issues (you can re-run it later)"
    else
        log_error "Happy Hare install.sh not found"
        log_warning "You'll need to configure Happy Hare manually"
        log_warning "Run: cd $HAPPY_HARE_DIR && ./install.sh"
    fi
    
    log_success "Happy Hare installation complete"
}

# ============================================================================
# CARTOGRAPHER PROBE INSTALLATION
# ============================================================================

install_cartographer() {
    if [[ "$INSTALL_CARTOGRAPHER" != "true" ]]; then
        log_info "Cartographer installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Cartographer Probe Support"
    
    # Clone or update repository
    git_clone_or_update "$CARTOGRAPHER_REPO" "$CARTOGRAPHER_DIR" "$CARTOGRAPHER_BRANCH"
    
    # Install Cartographer
    log_info "Installing Cartographer module..."
    cd "$CARTOGRAPHER_DIR"
    
    # Copy Cartographer module to Kalico extras
    if [[ -d "$KALICO_DIR" ]]; then
        log_info "Copying Cartographer module to Kalico extras..."
        cp -f cartographer.py "${KALICO_DIR}/klippy/extras/" || \
            log_warning "Failed to copy Cartographer module (may already exist)"
    fi
    
    # Install Cartographer-idm if present
    if [[ -f "cartographer-idm.py" ]]; then
        cp -f cartographer-idm.py "${KALICO_DIR}/klippy/extras/" 2>/dev/null || true
    fi
    
    log_success "Cartographer probe support installed"
}

# ============================================================================
# CROWSNEST INSTALLATION
# ============================================================================

install_crowsnest() {
    if [[ "$INSTALL_CROWSNEST" != "true" ]]; then
        log_info "Crowsnest installation disabled, skipping..."
        return 0
    fi
    
    print_header "Installing Crowsnest (Camera Streaming)"
    
    # Stop existing service
    stop_service "crowsnest"
    
    # Clone or update repository
    git_clone_or_update "$CROWSNEST_REPO" "$CROWSNEST_DIR" "$CROWSNEST_BRANCH"
    
    # Run crowsnest installer
    log_info "Running Crowsnest installation..."
    cd "$CROWSNEST_DIR"
    
    if [[ -f "tools/install.sh" ]]; then
        sudo bash tools/install.sh || log_warning "Crowsnest installation script failed (may be already installed)"
    elif [[ -f "install.sh" ]]; then
        sudo bash install.sh -k "${KALICO_DIR}" || log_warning "Crowsnest installation script failed (may be already installed)"
    fi
    
    # Create default crowsnest.conf if it doesn't exist
    if [[ ! -f "${CONFIG_DIR}/crowsnest.conf" ]] && [[ ! -f "${PRINTER_DATA_DIR}/config/crowsnest.conf" ]]; then
        log_info "Creating default crowsnest.conf..."
        cat > "${CONFIG_DIR}/crowsnest.conf" <<EOF
[crowsnest]
log_path: ${LOGS_DIR}/crowsnest.log
log_level: verbose

[cam 1]
mode: camera-streamer
enable_rtsp: true
rtsp_port: 8554
port: 8080
device: ${CAMERA_DEVICE}
resolution: 1280x720
max_fps: 15
EOF
    fi
    
    log_success "Crowsnest installation complete"
}

# ============================================================================
# POST-INSTALLATION SETUP
# ============================================================================

post_installation_setup() {
    print_header "Post-Installation Setup"
    
    # Create necessary directories
    log_info "Creating printer data directories..."
    mkdir -p "$PRINTER_DATA_DIR"
    mkdir -p "$CONFIG_DIR"
    mkdir -p "$LOGS_DIR"
    mkdir -p "$GCODES_DIR"
    mkdir -p "$COMMS_DIR"
    
    # Set proper permissions
    log_info "Setting directory permissions..."
    chmod 755 "$PRINTER_DATA_DIR"
    chmod 755 "$CONFIG_DIR"
    chmod 755 "$LOGS_DIR"
    chmod 755 "$GCODES_DIR"
    chmod 755 "$COMMS_DIR"
    
    # Add user to dialout group (for serial access)
    if ! groups "$KLIPPER_USER" | grep -q dialout; then
        log_info "Adding user to dialout group..."
        sudo usermod -aG dialout "$KLIPPER_USER"
    fi
    
    # Add user to tty group
    if ! groups "$KLIPPER_USER" | grep -q tty; then
        log_info "Adding user to tty group..."
        sudo usermod -aG tty "$KLIPPER_USER"
    fi
    
    log_success "Post-installation setup complete"
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    init_logging
    
    log_info "Starting software installation..."
    
    # Install system dependencies
    install_system_dependencies
    
    # Install components
    install_kalico
    install_moonraker
    install_mainsail
    install_happy_hare
    install_cartographer
    install_crowsnest
    
    # Post-installation setup
    post_installation_setup
    
    log_success "Software installation complete!"
    
    # Print next steps
    echo ""
    print_header "Next Steps"
    echo "1. Configure your printer.cfg in: $CONFIG_DIR"
    echo "2. Review moonraker.conf in: $CONFIG_DIR"
    echo "3. Run Happy Hare configuration: cd $HAPPY_HARE_DIR && ./install.sh"
    echo "4. Start services: sudo systemctl start klipper moonraker"
    echo "5. Access Mainsail at: http://$(hostname).local or http://$(hostname -I | awk '{print $1}')"
    echo ""
}

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
