#------------------Comando para verificar el DNS------------------------#
Get-ADDomain | Select-Object DnsRoot, NetBIOSName

# Parte 3: crear la OU LabUsers y los usuarios (2.4). Ejecutar despues del reinicio
#-----------------------------------------------------------------------#
New-ADOrganizationalUnit -Name "LabUsers" -Path "DC=lab,DC=internal"
#-----------------------------------------------------------------------#
$pass = Read-Host -AsSecureString "Contraseña para los usuarios"
#-----------------------------------------------------------------------#
$ou = "OU=LabUsers,DC=lab,DC=internal"
foreach ($u in "ana","luis","maria") {
  New-ADUser -Name $u -SamAccountName $u -UserPrincipalName "$u@lab.internal" `
    -Path $ou -AccountPassword $pass -Enabled $true -PasswordNeverExpires $true
}


#-------------------------Verificar usuarios creados-------------------#
Get-ADUser -Filter * -SearchBase "OU=LabUsers,DC=lab,DC=internal" | Select-Object Name, Enabled
