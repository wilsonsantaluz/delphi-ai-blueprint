"""Configuration of the architecture checker (docs/architecture/DEPENDENCY-RULES.md).

Kept separate from the engine so that a reviewer can see every exception and
every rule mode in one place. Additions to ALLOWED_CROSS_FEATURE need a reason.
"""

# Rule modes. "enforce" fails `validate.py fast`; "report" only prints.
# R9 is a heuristic and R10 a size warning: both stay "report".
RULE_MODES = {
    "R1": "enforce",  # ring direction
    "R2": "enforce",  # Core references no feature / names no entity
    "R3": "enforce",  # single-feature rule (aggregators)
    "R4": "enforce",  # cross-feature only through ALLOWED_CROSS_FEATURE
    "R5": "enforce",  # folder <-> namespace
    "R6": "enforce",  # forbidden libraries per ring
    "R7": "enforce",  # every source unit is a DCCReference of a project
    "R8": "enforce",  # every frame has a DFM and a controller in its feature
    "R9": "report",   # object created into a field without a release
    "R10": "report",  # unit/class size (warning, never the only criterion)
    "R11": "enforce", # unit dependency cycles
    "R12": "enforce", # controllers reach transport/infrastructure directly
    "AGG": "enforce", # historical aggregate unit names
}

RINGS = ("domain", "application", "infrastructure", "api", "desktop")

# Ring direction (DEPENDENCY-RULES §1). api -> infrastructure is allowed only
# in registration points.
RING_ALLOWED = {
    "domain": {"domain"},
    "application": {"domain", "application"},
    "infrastructure": {"domain", "application", "infrastructure"},
    "api": {"domain", "application", "api"},
    "desktop": {"desktop"},
}

# Third-party libraries per ring (DEPENDENCY-RULES §3).
FORBIDDEN_LIBRARIES = {
    "domain": r"FireDAC|Horse|Dext|RhemaVCL|Vcl\.|Winapi\.|Trysil|Data\.DB",
    "application": r"FireDAC|Horse|Dext|RhemaVCL|Vcl\.|Winapi\.|Trysil|Data\.DB",
    "infrastructure": r"Vcl\.|Dext|RhemaVCL|Horse",
    "api": r"FireDAC|Horse|Trysil|Vcl\.",
    "desktop": r"Dext|Horse|FireDAC|Trysil|Data\.DB",
}

# Shared (non-feature) second segments. Everything else is a feature.
CORE_SEGMENTS = {"core", "shell", "modules"}

# Feature vocabulary: unit segment -> feature, and the entity words a feature
# owns (used to detect aggregators and entity names inside Core).
FEATURE_ALIASES = {
    "customers": "customers", "customer": "customers",
    "users": "users", "accounts": "users",
    "roles": "roles",
    "audit": "audit",
    "logs": "logs",
    "dashboard": "dashboard",
    "preferences": "preferences", "settings": "preferences",
    "identity": "identity", "authentication": "identity", "auth": "identity",
    "login": "identity", "sessions": "identity", "security": "identity",
    "bootstrap": "bootstrap",
}
FEATURE_ENTITIES = {
    "customers": r"Customer",
    "users": r"Account|User(?!Id\b|Preference)",
    "roles": r"Role",
    "audit": r"AuditEvent|Event(?:Row|Dto|Response|Record)",
    "logs": r"Log(?:Row|Dto|Response|Record|Entry)|SystemLog",
    "dashboard": r"Dashboard",
    "preferences": r"Preference",
}

# DEPENDENCY-RULES §4. (from feature, to feature): reason.
ALLOWED_CROSS_FEATURE = {
    ("users", "roles"): "validate the role ids assigned to an account",
    ("users", "identity"): "authorization identity",
    ("customers", "identity"): "authorization identity",
    ("roles", "identity"): "authorization identity",
    ("audit", "identity"): "authorization identity",
    ("logs", "identity"): "authorization identity",
    ("dashboard", "identity"): "authorization identity",
    ("preferences", "identity"): "authorization identity",
    ("bootstrap", "identity"): "authorization identity",
    ("identity", "users"): "login verifies the credentials of a user account",
    ("bootstrap", "users"): "the first administrator is a user account",
    ("bootstrap", "roles"): "the first administrator receives the admin role",
}

# Registration points may reference every feature and, in the API ring,
# infrastructure. Matched against the lower-case unit name or file name.
REGISTRATION_POINTS = (
    r"blueprint\.api\.server",            # .dpr composition root
    r"blueprint\.desktop",                # Blueprint.Desktop.dpr (program name)
    r"blueprint\.api\.modules",
    r"blueprint\.api\.[a-z]+\.module",
    r"blueprint\.desktop\.modules",
    r"blueprint\.desktop\.[a-z]+\.module",
)

AGGREGATE_UNITS = {
    "blueprint.desktop.screens",
    "blueprint.desktop.controllers",
    "blueprint.application.administration",
    "blueprint.application.customers",
}

# Size warnings (R10).
MAX_UNIT_LINES = 400
MAX_PUBLIC_METHODS = 15
