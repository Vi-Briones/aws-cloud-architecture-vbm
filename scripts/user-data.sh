#!/bin/bash
dnf update -y
dnf install -y httpd php php-mysqli
systemctl start httpd
systemctl enable httpd

cat << 'EOF' > /var/www/html/index.php
<?php
$host   = "db-rds-vb.cpymccsgoawy.us-east-1.rds.amazonaws.com";
$user   = "admin";
$pass   = "CAMBIAR_POR_CONTRASENA_RDS";
$db     = "webapp_vb";
$s3_img = "https://bucket-vbm-2026.s3.us-east-1.amazonaws.com/imagen.jpg";

// Obtener ID de la instancia EC2 y Zona de Disponibilidad mediante IMDSv2
$token = @file_get_contents("http://169.254.169.254/latest/api/token", false, stream_context_create([
    "http" => ["method" => "PUT", "header" => "X-aws-ec2-metadata-token-ttl-seconds: 21600"]
]));
$ctx = stream_context_create(["http" => ["header" => "X-aws-ec2-metadata-token: $token"]]);
$instance_id = @file_get_contents("http://169.254.169.254/latest/meta-data/instance-id", false, $ctx) ?: "Instancia-Local";
$az = @file_get_contents("http://169.254.169.254/latest/meta-data/placement/availability-zone", false, $ctx) ?: "us-east-1";

// Conexión a Amazon RDS MySQL
$conn = new mysqli($host, $user, $pass, $db);
$db_status = $conn->connect_error ? "Error: " . $conn->connect_error : "Conectado exitosamente a RDS MySQL (webapp_vb)";

if (!$conn->connect_error) {
    $conn->query("CREATE TABLE IF NOT EXISTS registros_vb (
        id INT AUTO_INCREMENT PRIMARY KEY,
        nombre VARCHAR(100) NOT NULL,
        mensaje VARCHAR(255) NOT NULL,
        instancia VARCHAR(50),
        fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )");

    if ($_SERVER["REQUEST_METHOD"] === "POST" && !empty($_POST["nombre"]) && !empty($_POST["mensaje"])) {
        $stmt = $conn->prepare("INSERT INTO registros_vb (nombre, mensaje, instancia) VALUES (?, ?, ?)");
        $stmt->bind_param("sss", $_POST["nombre"], $_POST["mensaje"], $instance_id);
        $stmt->execute();
        $stmt->close();
    }
}
?>
