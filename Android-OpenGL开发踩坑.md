## EGLContext 存在多个版本
遇到典型问题： android.opengl.EGLContext cannot be cast to javax.microedition.khronos.egl.EGLContext。这一点和iOS开发中区别很大。iOS GLContext创建非常简洁，这个和iOS硬件闭环有一定关系。android硬件多样性，采用EGL管理。EGL版本也在迭代，导致EGL14 创建的EGLContext 和 EGL10创建的EGLContext是不同实例。
 所以在多线程共享纹理的时候需要注意，保证两个线程的EGLContext版本一致。

### EGL10创建的EGLContext 
javax.microedition.khronos.egl.EGLContext 是EGL10创建的gles context
```java
public void run() {
        EGL10 egl10 = (EGL10) EGLContext.getEGL();
        eglDisplay = egl10.eglGetDisplay(EGL10.EGL_DEFAULT_DISPLAY);
        int[] version = new int[2];
        egl10.eglInitialize(eglDisplay, version);

        EGLConfig[] configs = new EGLConfig[1];
        int[] numConfig = new int[1];
        egl10.eglChooseConfig(eglDisplay, CONFIG_PLAIN, configs, 1, numConfig);
        EGLConfig config = configs[0];

        int[] attrib_list_3_0 = {EGL_CONTEXT_CLIENT_VERSION, 3, EGL10.EGL_NONE };
        eglContext = egl10.eglCreateContext(eglDisplay, config, mSharedContext != null ? mSharedContext : EGL10.EGL_NO_CONTEXT, attrib_list_3_0);
        if (eglContext == EGL10.EGL_NO_CONTEXT) {
            LiveDebugLoggerV2.i(LOG_TAG,"try create gles2.0");
            int[] attrib_list_2_0 = {EGL_CONTEXT_CLIENT_VERSION, 2, EGL10.EGL_NONE };
            eglContext = egl10.eglCreateContext(eglDisplay, config, mSharedContext != null ? mSharedContext : EGL10.EGL_NO_CONTEXT, attrib_list_2_0);
        }

        eglSurface = egl10.eglCreatePbufferSurface(eglDisplay, config, new int[] {EGL10.EGL_WIDTH, 1, EGL10.EGL_HEIGHT, 1, EGL10.EGL_NONE});
        egl10.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext);
        //这里打印一下GLES版本
        printGLContextInfo();

        egl10.eglMakeCurrent(eglDisplay, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_CONTEXT);
        egl10.eglDestroySurface(eglDisplay, eglSurface);
        egl10.eglDestroyContext(eglDisplay, eglContext);
        egl10.eglTerminate(eglDisplay);
}
    public static void printGLContextInfo() {
        android.opengl.EGLDisplay currentDisplay = EGL14.eglGetCurrentDisplay();
        // 获取当前EGLContext
        android.opengl.EGLContext currentContext = EGL14.eglGetCurrentContext();
        // 获取当前EGLSurface
        android.opengl.EGLSurface currentSurfaceDraw = EGL14.eglGetCurrentSurface(EGL14.EGL_DRAW);
        android.opengl.EGLSurface currentSurfaceRead = EGL14.eglGetCurrentSurface(EGL14.EGL_READ);
        LiveDebugLoggerV2.i(LOG_TAG, "GLContext = " + currentContext.hashCode() + " currentDisplay = " + currentDisplay.hashCode() + " currentSurface = " + currentDisplay.hashCode() );
//        EGL10 egl10 = (EGL10) EGLContext.getEGL()
        if (currentContext == null) {
            LiveDebugLoggerV2.i(LOG_TAG, "currentContext = null");
        } else {
            String version = GLES20.glGetString(GLES20.GL_VERSION);
            String shaderVersion = GLES20.glGetString(GLES20.GL_SHADING_LANGUAGE_VERSION);
            LiveDebugLoggerV2.i(LOG_TAG, "OpenGL ES version:" + version + "  shaderVersion:" + shaderVersion);
        }
    }
```

### EGL14创建的EGLContext 
android.opengl.EGLContext 是EGL14及以后版本创建的gles context
```java
public void setUpGLContext() {
// 获取显示设备
        EGLDisplay eglDisplay = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY);
        if (eglDisplay == EGL14.EGL_NO_DISPLAY) {
            LiveDebugLoggerV2.i(TAG, "eglGetDisplay failed");
        }

// 初始化
        int[] version = new int[2];
        if (!EGL14.eglInitialize(eglDisplay, version, 0, version, 1)) {
            LiveDebugLoggerV2.i(TAG, "eglInitialize failed");
        }

// 配置属性
        int[] attribList = {
                EGL14.EGL_RED_SIZE, 8,
                EGL14.EGL_GREEN_SIZE, 8,
                EGL14.EGL_BLUE_SIZE, 8,
                EGL14.EGL_ALPHA_SIZE, 8,
                EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
                EGL14.EGL_NONE
        };

        EGLConfig[] configs = new EGLConfig[1];
        int[] numConfigs = new int[1];
        if (!EGL14.eglChooseConfig(eglDisplay, attribList, 0, configs, 0, configs.length, numConfigs, 0)) {
            LiveDebugLoggerV2.i(TAG, "eglChooseConfig failed");
        }

        // 创建一个EGLContext
        EGLContext eglContext = EGL14.EGL_NO_CONTEXT;
        boolean useGLES30 = true;
        if (useGLES30) {
            int[] attrib_list = {
                    EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, // This is for OpenGL ES 3.0, change to 2 if you need OpenGL ES 2.0
                    EGL14.EGL_NONE
            };
            eglContext = EGL14.eglCreateContext(eglDisplay, configs[0], mSharedContext != null ? mSharedContext : EGL14.EGL_NO_CONTEXT, attrib_list, 0);
        }
        if (eglContext == EGL14.EGL_NO_CONTEXT) {
            LiveDebugLoggerV2.i(TAG, "try create gles2.0");
            int[] attrib_list_2_0 = {EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE};
            eglContext = EGL14.eglCreateContext(eglDisplay, configs[0], mSharedContext != null ? mSharedContext : EGL14.EGL_NO_CONTEXT, attrib_list_2_0, 0);
        }
        if (eglContext == null || eglContext == EGL14.EGL_NO_CONTEXT) {
            LiveDebugLoggerV2.i(TAG, "eglCreateContext failed");
        }

        EGLSurface eglSurface = EGL14.eglCreatePbufferSurface(eglDisplay, configs[0], new int[]{EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE}, 0);
        if (eglSurface == null) {
            LiveDebugLoggerV2.i(TAG, "eglSurface failed");
        }
        EGL14.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext);

        //这里打印一下GLES版本
        printGLContextInfo();
    }

    public static void printGLContextInfo() {
        android.opengl.EGLDisplay currentDisplay = EGL14.eglGetCurrentDisplay();
        // 获取当前EGLContext
        android.opengl.EGLContext currentContext = EGL14.eglGetCurrentContext();
        if (currentContext == null) {
            LiveDebugLoggerV2.i(TAG, "currentContext = null");
        } else {
            LiveDebugLoggerV2.i(TAG, "GLContext = " + currentContext.hashCode() + " currentDisplay = " + currentDisplay.hashCode() + " currentSurface = " + currentDisplay.hashCode());

            String version = GLES20.glGetString(GLES20.GL_VERSION);
            String shaderVersion = GLES20.glGetString(GLES20.GL_SHADING_LANGUAGE_VERSION);
            LiveDebugLoggerV2.i(TAG, "OpenGL ES version:" + version + "  shaderVersion:" + shaderVersion);
        }
    }
```

