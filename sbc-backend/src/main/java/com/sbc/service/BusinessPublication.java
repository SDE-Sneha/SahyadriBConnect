package com.sbc.service;

import java.net.URI;

import org.springframework.util.StringUtils;

final class BusinessPublication {

    private BusinessPublication() {}

    static boolean validContact(String phone, String email, String website) {
        return (StringUtils.hasText(phone) || StringUtils.hasText(email) || StringUtils.hasText(website))
                && (!StringUtils.hasText(website) || validWebsite(website));
    }

    private static boolean validWebsite(String website) {
        try {
            URI uri = URI.create(website);
            return uri.getHost() != null && uri.getUserInfo() == null
                    && ("https".equalsIgnoreCase(uri.getScheme()) || "http".equalsIgnoreCase(uri.getScheme()));
        } catch (IllegalArgumentException invalid) {
            return false;
        }
    }
}
