allprojects {
    repositories {
        // Motor-jarene hentes lokalt: Gradles nedlastinger fra download.flutter.io
        // gikk på «Read timed out» time etter time på dette nettet, mens curl
        // hentet de samme filene på to minutter (se hent_motor.ps1).
        maven { url = uri("file:///C:/Users/toble/flutter-maven") }
        google()
        mavenCentral()
    }
}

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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
