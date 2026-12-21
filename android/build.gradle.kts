allprojects {
    repositories {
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
    project.plugins.withId("com.android.library") {
        // Align plugin compileSdk and installed CMake 4.1.2 before AGP reads DSL.
        project.extensions.findByType(
            com.android.build.api.variant.LibraryAndroidComponentsExtension::class.java
        )?.finalizeDsl { ext ->
            ext.compileSdk = 36
            if (ext.externalNativeBuild.cmake.path != null) {
                ext.externalNativeBuild.cmake.version = "4.1.2"
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
