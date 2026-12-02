package com.sbc.config;

import java.util.List;

import org.springframework.beans.factory.config.BeanFactoryPostProcessor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.core.env.Environment;
import org.springframework.util.StringUtils;

@Configuration(proxyBeanMethods = false)
@Profile("prod")
class ProductionDatasourceConfig {

    @Bean
    static BeanFactoryPostProcessor requireProductionDatasource(Environment environment) {
        return beanFactory -> {
            for (String property : List.of("url", "username", "password")) {
                String key = "spring.datasource." + property;
                String value;
                try {
                    value = environment.getProperty(key);
                } catch (IllegalArgumentException unresolvedPlaceholder) {
                    throw new IllegalStateException("Production requires " + key);
                }
                if (!StringUtils.hasText(value)) {
                    throw new IllegalStateException("Production requires " + key);
                }
            }
        };
    }
}
