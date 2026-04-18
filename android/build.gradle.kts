// Root build.gradle.kts

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Custom build directory setup for the FASTever ecosystem
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// Standard Clean Task
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Ensure the buildscript has the correct classpath for the Android Gradle Plugin
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Ensure this version matches your Flutter environment requirements
        classpath("com.android.tools.build:gradle:8.1.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.8.22")
        classpath("com.google.gms:google-services:4.3.15")
    }
}