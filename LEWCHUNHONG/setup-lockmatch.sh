# Update system
sudo apt update && sudo apt upgrade -y

# Install Node.js
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt install -y nodejs npm git

# Install PM2
sudo npm install -g pm2

# Install MySQL
sudo apt install -y mysql-server
sudo systemctl start mysql
sudo systemctl enable mysql

# Configure MySQL
sudo mysql <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'lkw988667';
CREATE DATABASE IF NOT EXISTS mufyp;
GRANT ALL PRIVILEGES ON mufyp.* TO 'root'@'%' IDENTIFIED BY 'lkw988667';
FLUSH PRIVILEGES;
EOF

# Allow remote MySQL connections
sudo sed -i 's/^bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf
sudo systemctl restart mysql

# Clone YOUR LockMatch repository
cd /home/azureuser
git clone https://github.com/LEWCHUNHONG/LockMatch.git
cd LockMatch

# Get VM public IP
PUBLIC_IP=$(curl -s http://checkip.amazonaws.com)
echo "Public IP: $PUBLIC_IP"

# Setup Backend
cd backend

# Create .env file
cat > .env << EOF
BASE_URL=http://$PUBLIC_IP:3000
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=lkw988667
DB_NAME=mufyp
PORT=3000
NODE_ENV=production
EOF

# Install dependencies
npm install

cd ..

# Setup Frontend
cd frontend

# Create .env file
cat > .env << EOF
EXPO_PUBLIC_API_URL=http://$PUBLIC_IP:3000
PORT=8081
HOST=0.0.0.0
EOF

# Install dependencies
npm install

cd ..

# Create PM2 config
cat > ecosystem.config.js << EOF
module.exports = {
  apps: [
    {
      name: 'lockmatch-backend',
      script: './backend/app.js',
      cwd: '/home/azureuser/LockMatch',
      env: {
        NODE_ENV: 'production',
        PORT: 3000
      }
    },
    {
      name: 'lockmatch-frontend',
      script: 'npm',
      args: 'start',
      cwd: '/home/azureuser/LockMatch/frontend',
      env: {
        PORT: 8081,
        HOST: '0.0.0.0'
      }
    }
  ]
};
EOF

# Start applications
pm2 start ecosystem.config.js
pm2 save

# Setup PM2 to start on boot
pm2 startup | tail -1 | sudo bash

echo "✅ Setup complete!"
echo "Backend: http://$PUBLIC_IP:3000"
echo "Frontend: http://$PUBLIC_IP:8081"
