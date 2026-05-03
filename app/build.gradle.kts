plugins {
  id("com.android.application")
}

android {
  namespace = "com.finapp.mobile"
  compileSdk = 35

  defaultConfig {
    applicationId = "com.finapp.mobile"
    minSdk = 26
    targetSdk = 35
    versionCode = 1
    versionName = "0.1.0"

    buildConfigField("String", "FINAPP_URL", "\"https://d34q2dpa1c89sh.cloudfront.net\"")
  }

  buildFeatures {
    buildConfig = true
  }
}

