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
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Evaluación Final Cloud - Vicente Briones (VB)</title>
    <style>
        body { font-family: Arial, sans-serif; background: #f4f6f9; margin: 0; padding: 30px; color: #222; }
        .container { max-width: 820px; margin: auto; background: #fff; padding: 25px 35px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.08); }
        .badge { display: inline-block; background: #232f3e; color: #ff9900; padding: 6px 12px; border-radius: 5px; font-weight: bold; margin-bottom: 10px; }
        .status { padding: 10px; background: #e8f5e9; border-left: 4px solid #2e7d32; margin: 15px 0; }
        img.s3-banner { max-width: 100%; max-height: 220px; border-radius: 8px; display: block; margin: 15px 0; border: 1px solid #ddd; }
        form { display: flex; gap: 10px; margin: 20px 0; flex-wrap: wrap; }
        input { padding: 10px; border: 1px solid #ccc; border-radius: 5px; flex: 1; }
        button { padding: 10px 20px; background: #ff9900; border: none; border-radius: 5px; font-weight: bold; cursor: pointer; }
        table { width: 100%; border-collapse: collapse; margin-top: 15px; }
        th, td { border: 1px solid #ddd; padding: 10px; text-align: left; }
        th { background: #232f3e; color: white; }
    </style>
</head>
<body>
<div class="container">
    <div class="badge">AWS Cloud Architecture - Vicente Briones (VB)</div>
    <h1>Aplicación Web Altamente Disponible</h1>
    <p><strong>Servidor EC2 atendiendo la solicitud:</strong> <?php echo htmlspecialchars($instance_id); ?> (Zona: <?php echo htmlspecialchars($az); ?>)</p>
    <div class="status"><strong>Estado Base de Datos:</strong> <?php echo htmlspecialchars($db_status); ?></div>

    <h3>Recurso Estático desde Amazon S3:</h3>
    <img class="s3-banner" src="<?php echo htmlspecialchars($s3_img); ?>" alt="Imagen alojada en S3">

    <h3>Registrar Dato en Amazon RDS:</h3>
    <form method="POST">
        <input type="text" name="nombre" placeholder="Tu nombre o nodo" required>
        <input type="text" name="mensaje" placeholder="Mensaje de prueba de persistencia" required>
        <button type="submit">Guardar en RDS</button>
    </form>

    <h3>Registros almacenados en RDS (<code>webapp_vb</code>):</h3>
    <table>
        <tr><th>ID</th><th>Nombre</th><th>Mensaje</th><th>Instancia EC2</th><th>Fecha</th></tr>
        <?php
        if (!$conn->connect_error) {
            $res = $conn->query("SELECT * FROM registros_vb ORDER BY id DESC LIMIT 10");
            while ($row = $res->fetch_assoc()) {
                echo "<tr><td>{$row['id']}</td><td>" . htmlspecialchars($row['nombre']) . "</td><td>" . htmlspecialchars($row['mensaje']) . "</td><td>{$row['instancia']}</td><td>{$row['fecha']}</td></tr>";
            }
            $conn->close();
        }
        ?>
    </table>
</div>
</body>
</html>
EOF
