region             = "eu-west-1"
cluster_name       = "my-eks-cluster"
cluster_version    = "1.32"
vpc_cidr           = "10.0.0.0/16"
node_desired_size  = 2
node_max_size      = 3
node_min_size      = 2
instance_types     = ["t3.medium"]