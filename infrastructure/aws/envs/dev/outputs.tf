output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "VPC IPv4 CIDR block."
  value       = module.network.vpc_cidr
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "private_subnet_cidrs" {
  description = "Private subnet CIDR blocks."
  value       = module.network.private_subnet_cidrs
}

output "nat_gateway_id" {
  description = "Single NAT Gateway ID."
  value       = module.network.nat_gateway_id
}

output "s3_endpoint_id" {
  description = "S3 Gateway VPC Endpoint ID."
  value       = module.network.s3_endpoint_id
}
