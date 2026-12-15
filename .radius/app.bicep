extension radius

param environment string

@secure()
param mysqlDbPassword string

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
    username: 'myadmin'
    password: mysqlDbPassword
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
    }
  }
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
      }
    }
  }
  dependsOn: [
    mysqlDb
  ]
}
