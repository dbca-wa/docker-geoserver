1. Customize the geoserver image build by Kartoza
  A. User: geoserver with uid 9999
  B. Group: geoserver with gid 9999


2. Fix some file permission issues caused by running user 'geoserver'

3. Fix function 'update_passwords.sh' implemented by Kartoza image
  A. Original logic always replace 'security/config.xml' 
  B. Original logic always change the value of the property 'name' to first admin user in users.xml
  C. Original logic always change the value of the property 'username' from 'admin' to the first admin user no matter whether the previous admin user is 'admin' or not.

