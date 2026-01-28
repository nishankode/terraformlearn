# Creating Provider
provider "aws" {
  region = "ap-south-1"
}

# Creating Variable for CIDR Blocks
variable "cidr" {
  default = "10.0.0.0/16"
}

# Creating Key Pair
resource "aws_key_pair" "day5learn" {
  key_name = "terraform-day5-learn"
  public_key = file("~/.ssh/id_rsa.pub")
}

# Creating VPC
resource "aws_vpc" "VPC" {
  cidr_block = var.cidr
}

# Creating Subnet
resource "aws_subnet" "SUB1" {
  vpc_id = aws_vpc.VPC.id
  cidr_block = "10.0.0.0/24"
  availability_zone = "ap-south-1a"
  map_public_ip_on_launch = true
}

# Creating Internet Gateway
resource "aws_internet_gateway" "IGW" {
  vpc_id = aws_vpc.VPC.id
}

# Creating Route Table
resource "aws_route_table" "RT" {
  vpc_id = aws_vpc.VPC.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.IGW.id
  }
}

# Creating Route Table Association
resource "aws_route_table_association" "RTA1" {
  subnet_id = aws_subnet.SUB1.id
  route_table_id = aws_route_table.RT.id
}

# Creating Security Group
resource "aws_security_group" "WEBSG" {
  name = "web"
  vpc_id = aws_vpc.VPC.id

  ingress {
    description = "HTTP from Internet"
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = -1
    cidr_blocks = ["0.0.0.0/0"]
  }

}

# Creating AWS Instance
resource "aws_instance" "day5learn" {
  ami = "ami-019715e0d74f695be"
  instance_type = "t3.micro"
  key_name = aws_key_pair.day5learn.key_name
  vpc_security_group_ids = [aws_security_group.WEBSG.id]
  subnet_id = aws_subnet.SUB1.id


  connection {
    type = "ssh"
    user = "ubuntu"
    private_key = file("~/.ssh/id_rsa")
    host = self.public_ip
  }

  provisioner "file" {
    source = "app.py"
    destination = "/home/ubuntu/app.py"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo apt update -y",
      "sudo apt install -y python3 python3-pip",
      "pip3 install Flask",
      "cd /home/ubuntu",
      "sudo nohup python3 app.py > app.log 2>&1 &"
    ]
  }
  

}

output "public_ip" {
  value = aws_instance.day5learn.public_ip
}