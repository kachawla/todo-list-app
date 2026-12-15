extension radius

param environment string

@secure()
param mysqlDbPassword string

@secure()
param registryUsername string

@secure()
param registryPassword string

var mysqlUsername = 'myadmin'

resource todoApp 'Radius.Core/applications@2025-08-01-preview' = {
  name: 'todo-list-app'
  properties: {
    environment: environment
  }
}

resource mysqlDb 'Radius.Data/mySqlDatabases@2025-08-01-preview' = {
  name: 'mysql'
  properties: {
    environment: environment
    application: todoApp.id
    codeReference: 'src/persistence/mysql.js#L30'
    database: 'todos'
    username: mysqlUsername
    password: mysqlDbPassword
  }
}

resource appSecrets 'Radius.Security/secrets@2025-08-01-preview' = {
  name: 'app-secrets'
  properties: {
    environment: environment
    application: todoApp.id
    codeReference: 'src/persistence/mysql.js#L10'
    data: {
      mysqlPassword: {
        value: mysqlDbPassword
      }
    }
  }
}

resource registryCreds 'Radius.Security/secrets@2025-08-01-preview' = {
  name: 'radius-ghcr-registry-creds'
  properties: {
    environment: environment
    application: todoApp.id
    codeReference: '.radius/app.bicep'
    data: {
      username: {
        value: registryUsername
      }
      password: {
        value: registryPassword
      }
    }
  }
}

resource appImage 'Radius.Compute/containerImages@2025-08-01-preview' = {
  name: 'app-image'
  properties: {
    environment: environment
    application: todoApp.id
    codeReference: 'Dockerfile#L3'
    build: {
      source: 'git::https://github.com/kachawla/todo-list-app.git?ref=c5d65119caec1cbbf6588ef6957fc374a57e9696'
      platforms: [
        'linux/amd64'
      ]
    }
  }
  dependsOn: [
    registryCreds
  ]
}

resource appContainer 'Radius.Compute/containers@2025-08-01-preview' = {
  name: 'app'
  properties: {
    environment: environment
    application: todoApp.id
    codeReference: 'src/index.js#L18'
    containers: {
      app: {
        image: appImage.properties.imageReference
        ports: {
          web: {
            containerPort: 3000
          }
        }
        env: {
          NODE_EXTRA_CA_CERTS: {
            value: '/etc/ssl/rds/mysql/ca.pem'
          }
          MYSQL_HOST: {
            value: mysqlDb.properties.host
          }
          MYSQL_USER: {
            value: mysqlUsername
          }
          MYSQL_DB: {
            value: mysqlDb.properties.database
          }
          MYSQL_PASSWORD: {
            valueFrom: {
              secretKeyRef: {
                secretName: appSecrets.name
                key: 'mysqlPassword'
              }
            }
          }
        }
        volumeMounts: [
          {
            volumeName: 'mysqlDbCa'
            mountPath: '/etc/ssl/rds/mysql'
          }
        ]
      }
    }
    volumes: {
      mysqlDbCa: {
        secretName: '${length(mysqlDb.name) <= 43 && mysqlDb.name == toLower(mysqlDb.name) ? mysqlDb.name : '${toLower(take(mysqlDb.name, 29))}-${uniqueString(mysqlDb.name)}'}-mysql-rds-ca'
      }
    }
  }
}
