#!/bin/bash

# Credits https://github.com/geosolutions-it/docker-geoserver for this script that allows a user to pass a password
# or username on runtime.

# Source the functions from other bash scripts
# The original logic alwasy overwrites security/config.xml, security/role and security/usergroup

source /scripts/env-data.sh
source /scripts/functions.sh

# Setup install directory
GEOSERVER_INSTALL_DIR="$(detect_install_dir)"



if [[ "${USE_DEFAULT_CREDENTIALS}" =~ [Ff][Aa][Ll][Ss][Ee] ]]; then
  USERS_XML=${USERS_XML:-${GEOSERVER_DATA_DIR}/security/usergroup/default/users.xml}
  ROLES_XML=${ROLES_XML:-${GEOSERVER_DATA_DIR}/security/role/default/roles.xml}
  CLASSPATH=${CLASSPATH:-${GEOSERVER_INSTALL_DIR}/webapps/${GEOSERVER_CONTEXT_ROOT}/WEB-INF/lib/}

  function password_reset() {
      if [[ ! -f ${GEOSERVER_DATA_DIR}/security/config.xml ]];then
          cp -r ${CATALINA_HOME}/security ${GEOSERVER_DATA_DIR}
          sed -i '/<readOnly>false<\/readOnly>/a <loginEnabled>false<\/loginEnabled>' ${GEOSERVER_DATA_DIR}/security/config.xml
          touch ${EXTRA_CONFIG_DIR}/.security.lock
      fi

      # Create random password if none is provided
      if [[ -z ${GEOSERVER_ADMIN_PASSWORD} ]]; then
            generate_random_string 15
            GEOSERVER_ADMIN_PASSWORD=${RAND}
            echo $GEOSERVER_ADMIN_PASSWORD >${GEOSERVER_DATA_DIR}/security/pass.txt
            if [[ ${SHOW_PASSWORD} =~ [Tt][Rr][Uu][Ee] ]];then
              echo -e "\e[32m -------------------------------------------------------------------------------- \033[0m"
              echo -e "[Entrypoint] GENERATED GeoServer Random PASSWORD is: \e[1;31m $GEOSERVER_ADMIN_PASSWORD \033[0m"
            fi
            echo "GEOSERVER_ADMIN_PASSWORD" >> /tmp/set_vars.txt
            unset RAND
      fi

      # Get current GeoServer admin user
      IFS=','
      read -a geopass <<< "$GEOSERVER_ADMIN_PASSWORD"
      file_env 'GEOSERVER_ADMIN_PASSWORD'

      # Get current GeoServer admin user
      IFS=','
      read -a geouser <<< "$GEOSERVER_ADMIN_USER"
      file_env GEOSERVER_ADMIN_USER

      export GEOSERVER_ADMIN_DEFAULT_USER='admin'

      # Get encrypted admin password

      COUNT_GEOSERVER_ADMIN_USER=$(echo "$GEOSERVER_ADMIN_USER" | tr ',' '\n' | wc -l)
      COUNT_GEOSERVER_ADMIN_PASSWORD=$(echo "$GEOSERVER_ADMIN_PASSWORD" | tr ',' '\n' | wc -l)
      if [[ ${COUNT_GEOSERVER_ADMIN_USER} -eq ${COUNT_GEOSERVER_ADMIN_PASSWORD} ]]; then

        for ((i = 0; i < ${COUNT_GEOSERVER_ADMIN_PASSWORD}; i++)); do
          user="${geouser[$i]}"
          pass="${geopass[$i]}"

          export PWD_HASH=$(make_hash "$pass" "$CLASSPATH" "$HASHING_ALGORITHM")
          ESCAPED_GEOSERVER_ADMIN_USER=$(printf '%s\n' "$user" | sed 's/[&/\]/\\&/g')
          ESCAPED_PWD_HASH=$(printf '%s\n' "$PWD_HASH" | sed 's/[&/\]/\\&/g')

          if [[ $(grep -E "<user [^<>\/]*((name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\"[^<>\/]+password=\"[^\"]*\")|(password=\"[^\"]*\"[^<>\/]+name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\"))[^<>\/]*\/>" ${USERS_XML} | wc -l) -ne 0 ]]; then
            echo "Reset the password of the admin user '${user}'"
            sed -i -E "s/<user [^<>\/]*((name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\"[^<>\/]+password=\"[^\"]*\")|(password=\"[^\"]*\"[^<>\/]+name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\"))[^<>\/]*\/>/<user enabled=\"true\" name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\" password=\"${ESCAPED_PWD_HASH}\"\/>/" ${USERS_XML}
          elif [[ ${i} -eq 0 ]] && [[ $(grep -E "<user [^<>\/]*((name=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"[^<>\/]+password=\"[^\"]*\")|(password=\"[^\"]*\"[^<>\/]+name=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"))[^<>\/]*\/>" ${USERS_XML} | wc -l) -ne 0 ]]; then
            echo "Change the default admin user from '${GEOSERVER_ADMIN_DEFAULT_USER}' to '${user}'"
            sed -i -E "s/<user [^<>\/]*((name=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"[^<>\/]+password=\"[^\"]*\")|(password=\"[^\"]*\"[^<>\/]+name=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"))[^<>\/]*\/>/<user enabled=\"true\" name=\"${ESCAPED_GEOSERVER_ADMIN_USER}\" password=\"${ESCAPED_PWD_HASH}\"\/>/" ${USERS_XML}
          else
            echo "Add new admin user '${user}'"
            sed -i "/<\/users>/i \        <user enabled=\"true\" name=\"$ESCAPED_GEOSERVER_ADMIN_USER\" password=\"$ESCAPED_PWD_HASH\"/>" "$USERS_XML"
          fi

          if [[ $(grep -E "<userRoles [^<>\/]*username=\"${ESCAPED_GEOSERVER_ADMIN_USER}\"[^<>\/]*>" ${ROLES_XML} | wc -l) -ne 0 ]]; then
            echo "The admin user '${user}' already has the role 'ADMIN'."
          elif [[ ${i} -eq 0 ]] && [[ $(grep -E "<userRoles [^<>\/]*username=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"[^<>\/]*>" ${ROLES_XML} | wc -l) -ne 0 ]]; then
            echo "Rename the default admin user from '${GEOSERVER_ADMIN_DEFAULT_USER}' to '${user}' in file '${ROLES_XML}'"
            sed -i -E "s/<userRoles [^<>\/]*username=\"${GEOSERVER_ADMIN_DEFAULT_USER}\"[^<>\/]*>/<userRoles username=\"${ESCAPED_GEOSERVER_ADMIN_USER}\">/" ${ROLES_XML}
          else
            echo "Grant the role 'ADMIN' to new admin user '${user}'"
            sed -i "/<\/userList>/i \       <userRoles username=\"$ESCAPED_GEOSERVER_ADMIN_USER\">\n            <roleRef roleID=\"ADMIN\"/>\n        </userRoles>" "$ROLES_XML"
          fi
        done
      else
         echo -e "\e[32m -------------------------------------------------------------------------------- \033[0m"
         echo -e "\e[32m [Entrypoint] Passwords and usernames have mismatch so we skip this and use:\033[0m \e[1;31m default credentials \033[0m"

    fi
    # Set password encoding
    sed -i 's/pbePasswordEncoder/strongPbePasswordEncoder/g' ${GEOSERVER_DATA_DIR}/security/config.xml


  } # end password reset


  password_reset


# end final if
fi

# Get values from settings and use them instead of setting them
if [[ -f ${EXTRA_CONFIG_DIR}/users.xml ]]; then
      cp ${EXTRA_CONFIG_DIR}/users.xml ${GEOSERVER_DATA_DIR}/security/usergroup/default/
fi
if [[ -f ${EXTRA_CONFIG_DIR}/roles.xml ]]; then
      cp ${EXTRA_CONFIG_DIR}/roles.xml ${GEOSERVER_DATA_DIR}/security/role/default/roles.xml
fi


if [[ -f /tmp/set_vars.txt ]];then
  for vars in $(cat /tmp/set_vars.txt);do unset $vars;done
  rm /tmp/set_vars.txt
fi
