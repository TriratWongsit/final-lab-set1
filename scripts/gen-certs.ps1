# gen-certs.ps1 — สร้าง self-signed certificate สำหรับ Windows
# รันใน PowerShell จาก root ของโปรเจกต์ final-lab-set1

# สร้างโฟลเดอร์ถ้ายังไม่มี
New-Item -ItemType Directory -Force -Path "nginx\certs" | Out-Null

# ตรวจสอบว่ามี openssl หรือไม่
$opensslPath = Get-Command openssl -ErrorAction SilentlyContinue
if ($opensslPath) {
    # ถ้ามี openssl (เช่น Git Bash / WSL PATH)
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 `
        -keyout nginx\certs\key.pem `
        -out    nginx\certs\cert.pem `
        -subj "/C=TH/ST=ChiangMai/L=ChiangMai/O=RMUTL/OU=ENGSE207/CN=localhost"
    Write-Host "✅ Certificate created in nginx\certs\" -ForegroundColor Green
} else {
    # ถ้าไม่มี openssl — ใช้ PowerShell built-in
    $cert = New-SelfSignedCertificate `
        -DnsName "localhost" `
        -CertStoreLocation "cert:\LocalMachine\My" `
        -NotAfter (Get-Date).AddDays(365) `
        -KeyAlgorithm RSA `
        -KeyLength 2048

    # Export cert.pem
    $certBase64 = [Convert]::ToBase64String($cert.RawData, [System.Base64FormattingOptions]::InsertLineBreaks)
    Set-Content -Path "nginx\certs\cert.pem" -Value "-----BEGIN CERTIFICATE-----`n$certBase64`n-----END CERTIFICATE-----"

    # Export key.pem (ต้องการ password ชั่วคราว)
    $pwd = ConvertTo-SecureString -String "temp" -Force -AsPlainText
    $pfxPath = "nginx\certs\temp.pfx"
    Export-PfxCertificate -Cert $cert -FilePath $pfxPath -Password $pwd | Out-Null

    Write-Host "⚠️  PowerShell built-in ไม่สามารถ export private key เป็น PEM โดยตรงได้" -ForegroundColor Yellow
    Write-Host "👉 กรุณาใช้วิธีใดวิธีหนึ่งด้านล่างแทน" -ForegroundColor Yellow
    Remove-Item $pfxPath -ErrorAction SilentlyContinue
}
