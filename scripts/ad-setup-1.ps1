# Parte 1: instalar el rol AD DS (2.2)
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Parte 2: crear el dominio lab.internal (2.3). El servidor se reinicia al terminar
$pwd = Read-Host -AsSecureString "Contraseña DSRM"
Install-ADDSForest -DomainName "lab.internal" -DomainNetbiosName "LAB" -SafeModeAdministratorPassword $pwd -InstallDns -Force
