CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE users (
    id uuid DEFAULT gen_random_uuid(),
    cognito_issuer varchar(255),
    cognito_subject varchar(255),
    display_name text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    deletion_started_at timestamptz,
    deleted_at timestamptz,
    CONSTRAINT pk_users PRIMARY KEY (id),
    CONSTRAINT uq_users_cognito_identity UNIQUE (cognito_issuer, cognito_subject),
    CONSTRAINT ck_users_cognito_identity_by_deletion CHECK (
        (deleted_at IS NULL
            AND cognito_issuer IS NOT NULL AND btrim(cognito_issuer) <> ''
            AND cognito_subject IS NOT NULL AND btrim(cognito_subject) <> '')
        OR (deleted_at IS NOT NULL AND cognito_issuer IS NULL AND cognito_subject IS NULL)
    ),
    CONSTRAINT ck_users_deleted_profile CHECK (
        deleted_at IS NULL
        OR (deletion_started_at IS NOT NULL AND deletion_started_at <= deleted_at AND display_name IS NULL)
    )
);

CREATE TABLE businesses (
    id uuid DEFAULT gen_random_uuid(),
    owner_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    phone text,
    email text,
    website text,
    status text NOT NULL DEFAULT 'PENDING',
    publication_consented_at timestamptz NOT NULL,
    publication_policy_version text NOT NULL,
    status_changed_at timestamptz NOT NULL DEFAULT now(),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    deleted_at timestamptz,
    version bigint NOT NULL DEFAULT 0,
    CONSTRAINT pk_businesses PRIMARY KEY (id),
    CONSTRAINT fk_businesses_owner FOREIGN KEY (owner_id) REFERENCES users (id),
    CONSTRAINT ck_businesses_status CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED')),
    CONSTRAINT ck_businesses_version_nonnegative CHECK (version >= 0),
    CONSTRAINT ck_businesses_name_nonblank CHECK (btrim(name) <> ''),
    CONSTRAINT ck_businesses_policy_version_nonblank CHECK (btrim(publication_policy_version) <> ''),
    CONSTRAINT ck_businesses_contact_required CHECK (
        NULLIF(btrim(phone), '') IS NOT NULL
        OR NULLIF(btrim(email), '') IS NOT NULL
        OR NULLIF(btrim(website), '') IS NOT NULL
    )
);

CREATE TABLE categories (
    id uuid DEFAULT gen_random_uuid(),
    parent_id uuid,
    slug text NOT NULL,
    name text NOT NULL,
    CONSTRAINT pk_categories PRIMARY KEY (id),
    CONSTRAINT fk_categories_parent FOREIGN KEY (parent_id) REFERENCES categories (id),
    CONSTRAINT uq_categories_slug UNIQUE (slug),
    CONSTRAINT ck_categories_slug_format CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    CONSTRAINT ck_categories_name_nonblank CHECK (btrim(name) <> ''),
    CONSTRAINT ck_categories_parent_not_self CHECK (parent_id <> id)
);

CREATE TABLE business_categories (
    business_id uuid NOT NULL,
    category_id uuid NOT NULL,
    CONSTRAINT pk_business_categories PRIMARY KEY (business_id, category_id),
    CONSTRAINT fk_business_categories_business FOREIGN KEY (business_id) REFERENCES businesses (id) ON DELETE CASCADE,
    CONSTRAINT fk_business_categories_category FOREIGN KEY (category_id) REFERENCES categories (id)
);

CREATE TABLE business_locations (
    id uuid DEFAULT gen_random_uuid(),
    business_id uuid NOT NULL,
    country_code varchar(2) NOT NULL,
    region text,
    city text NOT NULL,
    postal_code text,
    address_line_1 text,
    address_line_2 text,
    is_primary boolean NOT NULL DEFAULT false,
    CONSTRAINT pk_business_locations PRIMARY KEY (id),
    CONSTRAINT fk_business_locations_business FOREIGN KEY (business_id) REFERENCES businesses (id) ON DELETE CASCADE,
    CONSTRAINT ck_business_locations_country_code_format CHECK (country_code ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_business_locations_city_nonblank CHECK (btrim(city) <> ''),
    CONSTRAINT ck_business_locations_region_nonblank CHECK (region IS NULL OR btrim(region) <> ''),
    CONSTRAINT ck_business_locations_postal_code_nonblank CHECK (postal_code IS NULL OR btrim(postal_code) <> ''),
    CONSTRAINT ck_business_locations_address_line_1_nonblank CHECK (address_line_1 IS NULL OR btrim(address_line_1) <> ''),
    CONSTRAINT ck_business_locations_address_line_2_nonblank CHECK (address_line_2 IS NULL OR btrim(address_line_2) <> ''),
    CONSTRAINT ck_business_locations_address_line_2_requires_line_1 CHECK (address_line_2 IS NULL OR address_line_1 IS NOT NULL)
);

CREATE TABLE business_status_history (
    id uuid DEFAULT gen_random_uuid(),
    business_id uuid NOT NULL,
    actor_user_id uuid NOT NULL,
    from_status text,
    to_status text NOT NULL,
    business_version bigint NOT NULL,
    occurred_at timestamptz NOT NULL DEFAULT now(),
    reason text,
    CONSTRAINT pk_business_status_history PRIMARY KEY (id),
    CONSTRAINT fk_business_status_history_business FOREIGN KEY (business_id) REFERENCES businesses (id),
    CONSTRAINT fk_business_status_history_actor FOREIGN KEY (actor_user_id) REFERENCES users (id),
    CONSTRAINT uq_business_status_history_business_version UNIQUE (business_id, business_version),
    CONSTRAINT ck_business_status_history_from_status CHECK (
        from_status IS NULL OR from_status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED')
    ),
    CONSTRAINT ck_business_status_history_to_status CHECK (to_status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED')),
    CONSTRAINT ck_business_status_history_transition_version CHECK (
        (from_status IS NULL AND business_version = 0 AND to_status = 'PENDING')
        OR (from_status IS NOT NULL AND from_status <> to_status AND business_version > 0)
    ),
    CONSTRAINT ck_business_status_history_reason_required CHECK (
        to_status NOT IN ('REJECTED', 'SUSPENDED') OR (reason IS NOT NULL AND btrim(reason) <> '')
    )
);

CREATE TABLE audit_logs (
    id uuid DEFAULT gen_random_uuid(),
    actor_user_id uuid,
    action text NOT NULL,
    target_type text NOT NULL,
    target_id uuid NOT NULL,
    outcome text NOT NULL DEFAULT 'SUCCESS',
    occurred_at timestamptz NOT NULL DEFAULT now(),
    reason_code text,
    CONSTRAINT pk_audit_logs PRIMARY KEY (id),
    CONSTRAINT fk_audit_logs_actor FOREIGN KEY (actor_user_id) REFERENCES users (id),
    CONSTRAINT ck_audit_logs_target_type CHECK (target_type IN ('USER', 'BUSINESS', 'CATEGORY', 'ACCOUNT_DELETION_REQUEST')),
    CONSTRAINT ck_audit_logs_action_nonblank CHECK (btrim(action) <> ''),
    CONSTRAINT ck_audit_logs_reason_code_nonblank CHECK (reason_code IS NULL OR btrim(reason_code) <> ''),
    CONSTRAINT ck_audit_logs_outcome_success CHECK (outcome = 'SUCCESS')
);

CREATE TABLE account_deletion_requests (
    id uuid DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL,
    requested_at timestamptz NOT NULL DEFAULT now(),
    next_attempt_at timestamptz NOT NULL DEFAULT now(),
    attempt_count integer NOT NULL DEFAULT 0,
    lease_token uuid,
    lease_expires_at timestamptz,
    last_error_code text,
    completed_at timestamptz,
    CONSTRAINT pk_account_deletion_requests PRIMARY KEY (id),
    CONSTRAINT fk_account_deletion_requests_user FOREIGN KEY (user_id) REFERENCES users (id),
    CONSTRAINT uq_account_deletion_requests_user UNIQUE (user_id),
    CONSTRAINT ck_account_deletion_requests_attempt_count CHECK (attempt_count >= 0),
    CONSTRAINT ck_account_deletion_requests_lease_pair CHECK ((lease_token IS NULL) = (lease_expires_at IS NULL)),
    CONSTRAINT ck_account_deletion_requests_completion CHECK (
        completed_at IS NULL
        OR (lease_token IS NULL AND lease_expires_at IS NULL AND completed_at >= requested_at)
    ),
    CONSTRAINT ck_account_deletion_requests_error_code_nonblank CHECK (last_error_code IS NULL OR btrim(last_error_code) <> '')
);

CREATE INDEX ix_businesses_public_name ON businesses (lower(name), id)
    WHERE status = 'APPROVED' AND deleted_at IS NULL;

CREATE INDEX ix_businesses_public_keyword_trgm ON businesses
    USING gin ((lower(name) || ' ' || lower(coalesce(description, ''))) gin_trgm_ops)
    WHERE status = 'APPROVED' AND deleted_at IS NULL;

CREATE INDEX ix_businesses_owner_updated ON businesses (owner_id, updated_at DESC, id DESC);

CREATE INDEX ix_businesses_live_moderation_queue ON businesses (status, status_changed_at, id)
    WHERE deleted_at IS NULL;

CREATE INDEX ix_categories_parent ON categories (parent_id, id);

CREATE INDEX ix_categories_name ON categories (lower(name), id);

CREATE INDEX ix_business_categories_category_business ON business_categories (category_id, business_id);

CREATE UNIQUE INDEX ux_business_locations_primary ON business_locations (business_id)
    WHERE is_primary;

CREATE INDEX ix_business_locations_business ON business_locations (business_id, id);

CREATE INDEX ix_business_locations_country_region ON business_locations (country_code, lower(region), business_id);

CREATE INDEX ix_business_locations_city ON business_locations (lower(city), business_id);

CREATE INDEX ix_business_locations_city_trgm ON business_locations USING gin (lower(city) gin_trgm_ops);

CREATE INDEX ix_audit_logs_target_occurred ON audit_logs (target_type, target_id, occurred_at DESC, id DESC);

CREATE INDEX ix_account_deletion_requests_pending ON account_deletion_requests (next_attempt_at, id)
    WHERE completed_at IS NULL;
