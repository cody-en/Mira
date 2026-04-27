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

// FIX: Ép buộc tất cả subprojects (plugins) dùng SDK 36 để sửa lỗi lStar và verify resources
subprojects {
    afterEvaluate {
        if (project.hasProperty("android")) {
            val android = project.extensions.getByName("android") as com.android.build.gradle.BaseExtension
            
            // Ép SDK lên 36 để tương thích với các thuộc tính mới như lStar
            android.compileSdkVersion(36)
            
            if (android.namespace == null) {
                // Lấy namespace dựa trên tên project nếu chưa có (fix lỗi Isar cũ)
                android.namespace = "dev.isar.${project.name.replace("-", "_")}"
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
