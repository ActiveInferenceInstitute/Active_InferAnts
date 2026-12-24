plugins {
    kotlin("jvm") version "1.9.10"
    application
}

group = "com.activeinference"
version = "1.0.0"

repositories {
    mavenCentral()
}

application {
    mainClass.set("com.activeinference.MainKt")
}
