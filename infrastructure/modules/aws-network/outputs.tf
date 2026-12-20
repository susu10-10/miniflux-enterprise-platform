output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "IPv4 CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets across both Availability Zones."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets across both Availability Zones (EKS nodes and RDS)."
  value       = aws_subnet.private[*].id
}

output "private_subnet_cidrs" {
  description = "IPv4 CIDR blocks of the private subnets (used for RDS NetworkPolicy egress rules)."
  value       = aws_subnet.private[*].cidr_block
}

output "nat_gateway_id" {
  description = "ID of the single NAT Gateway, or null when enable_nat_gateway is false."
  value       = var.enable_nat_gateway ? aws_nat_gateway.this[0].id : null
}

output "s3_endpoint_id" {
  description = "ID of the S3 Gateway VPC Endpoint attached to the private route table."
  value       = aws_vpc_endpoint.s3.id
}
