# ADR-0001 — Modular monolith

Status: accepted (initial design). Decision: one server process exposing a Horse REST API and a separate Delphi VCL desktop client. Domain and Application ports are framework-agnostic; Infrastructure implements the ports. A composition root creates dependencies. Modules remain logically separate; no premature microservice decomposition.

Consequences: testable core, explicit boundaries, later database transport replacements. Current source is **not yet an end-to-end compiled implementation**.
