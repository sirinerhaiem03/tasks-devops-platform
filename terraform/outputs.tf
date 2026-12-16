output "public_ip" {
  value = aws_instance.k3s.public_ip
}
output "ssh" {
  value = "ssh ubuntu@${aws_instance.k3s.public_ip}"
}
