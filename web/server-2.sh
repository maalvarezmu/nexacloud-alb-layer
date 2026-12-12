#!/bin/bash
dnf update -y
dnf install -y httpd
systemctl start httpd
systemctl enable httpd

# Read the instance ID and Availability Zone through IMDSv2
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Generate the HTML page
cat <<EOF > /var/www/html/index.html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>NexaCloud - Balanceador</title>
    <style>
        body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; background-color: #ffffff; color: #333; margin: 40px auto; max-width: 800px; padding: 0 20px; }
        .header-text { margin-bottom: 20px; }
        .header-text h2 { margin: 0 0 5px 0; font-size: 24px; color: #111; }
        .header-text p { margin: 0; font-size: 14px; color: #666; }
        .card { border: 1px solid #e0e0e0; border-radius: 8px; overflow: hidden; box-shadow: 0 4px 6px rgba(0,0,0,0.05); }
        .card-header { background: linear-gradient(to right, #2b6cb0, #319795); color: white; text-align: center; padding: 30px 20px; }
        .card-header h1 { margin: 0 0 10px 0; font-size: 28px; font-weight: 500; }
        .card-header p { margin: 0; font-size: 16px; opacity: 0.9; }
        .card-body { padding: 30px; background-color: #fafafa; }
        .badge { display: inline-block; background-color: #def7ec; color: #046c4e; padding: 4px 12px; border-radius: 9999px; font-size: 12px; font-weight: 600; margin-bottom: 15px; }
        .info-box { background: white; padding: 20px; border-radius: 6px; border: 1px solid #eaeaea; margin-bottom: 15px; }
        .info-box p { margin: 0 0 10px 0; font-size: 15px; }
        .info-box:last-child { margin-bottom: 0; }
        .info-box h3 { margin: 0 0 10px 0; font-size: 16px; color: #333; }
        code { background-color: #f1f5f9; padding: 4px 8px; border-radius: 4px; font-family: monospace; color: #475569; font-size: 14px; }
        .footer { text-align: center; margin-top: 20px; font-size: 12px; color: #888; }
    </style>
</head>
<body>
    <div class="header-text">
        <h2>Balanceador de carga</h2>
        <p>Muestra la respuesta del balanceador de carga, consultada cada segundo. Cada petición puede ser atendida por un servidor distinto.</p>
    </div>
    <div class="card">
        <div class="card-header">
            <h1>Bienvenido a NexaCloud</h1>
            <p>Soluciones en la nube para su empresa</p>
        </div>
        <div class="card-body">
            <div class="info-box">
                <span class="badge">Servicio disponible</span>
                <p>Esta respuesta la atendió</p>
                <p>Servidor <code>$INSTANCE_ID</code> · Zona <code>$AZ</code></p>
            </div>
            <div class="info-box">
                <h3>Quiénes somos</h3>
                <p>En NexaCloud diseñamos, desplegamos y operamos la infraestructura de nuestros clientes con alta disponibilidad, seguridad y costos bajo control.</p>
            </div>
        </div>
    </div>
    <div class="footer">
        Última actualización: <span id="time"></span> - respuesta HTTP 200
    </div>
    <script>
        document.getElementById('time').innerText = new Date().toLocaleTimeString('en-US');
    </script>
</body>
</html>
EOF
