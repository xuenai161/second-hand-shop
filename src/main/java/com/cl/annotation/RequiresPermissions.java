package com.cl.annotation;

import java.lang.annotation.*;

/**
 * 权限验证注解
 */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface RequiresPermissions {
    String[] value() default {};
    String logical() default "AND";
}
