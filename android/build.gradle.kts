allprojects {
    repositories {
        google()
        mavenCentral()
        // Repositorio publicado por el SDK Spike que ya utiliza la app.
        maven {
            url = uri("https://gitlab.com/api/v4/projects/43396247/packages/maven")
            content { includeGroup("com.spikeapi.sdk") }
        }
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
