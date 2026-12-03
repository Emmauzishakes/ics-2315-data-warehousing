// ============================================================================
// ICS 2315 Assignment 2: Neo4j Graph Schema & Severity Analytics (Traffic Data)
// ============================================================================

// 1. Uniqueness Constraints & Indexes on Core Nodes
CREATE CONSTRAINT accident_id_unique IF NOT EXISTS
FOR (a:Accident) REQUIRE a.accident_id IS UNIQUE;

CREATE CONSTRAINT traffic_corridor_unique IF NOT EXISTS
FOR (t:Traffic) REQUIRE t.corridor_id IS UNIQUE;

CREATE CONSTRAINT county_name_unique IF NOT EXISTS
FOR (c:County) REQUIRE c.name IS UNIQUE;

CREATE CONSTRAINT cause_name_unique IF NOT EXISTS
FOR (ca:AccidentCause) REQUIRE ca.name IS UNIQUE;

// 2. Graph Ingestion & Severity-Rated Relationship Modeling (Parameterized UNWIND)
UNWIND $rows AS row
MERGE (c:County {name: row.county})
MERGE (ca:AccidentCause {name: row.accident_cause})
SET ca.base_fatality_rate = row.accident_cause_deaths

// Core Node 1: Traffic (Highway/Road Corridor Flow within a County)
MERGE (t:Traffic {corridor_id: row.corridor_id})
SET t.road_highway = row.road_highway,
    t.county = row.county,
    t.road_highway_freq = row.road_highway_freq,
    t.traffic_density_tier = CASE
        WHEN row.road_highway_freq >= 6 THEN 'High Congestion'
        WHEN row.road_highway_freq >= 3 THEN 'Moderate Congestion'
        ELSE 'Low Congestion'
    END

// Core Node 2: Accident (Individual Crash Event)
MERGE (a:Accident {accident_id: row.accident_id})
SET a.date = date(row.date),
    a.accident_spot = row.accident_spot,
    a.area = row.area,
    a.victims = row.victims,
    a.total_dead = row.total_dead,
    a.accident_spot_freq = row.accident_spot_freq,
    a.risk_level = row.risk_level

// Severity-Rated Relationship between Core Nodes (:Accident)-[:IMPACTS_TRAFFIC]->(:Traffic)
MERGE (a)-[r:IMPACTS_TRAFFIC]->(t)
SET r.severity_rating = row.severity_rating,     // 'severe', 'moderate', or 'minor'
    r.severity_score = row.severity_score,       // Composite numeric index (1-100)
    r.fatalities = row.total_dead,
    r.cause = row.accident_cause

// Supporting Context Relationships
MERGE (a)-[:CAUSED_BY]->(ca)
MERGE (t)-[:LOCATED_IN]->(c);

// ============================================================================
// 3. Analytical Cypher Queries (Run in Neo4j Workspace for Graph Visuals)
// ============================================================================

// Query A: Visualize All Severe Traffic Impacts & Highway Corridors
MATCH path = (a:Accident)-[r:IMPACTS_TRAFFIC {severity_rating: 'severe'}]->(t:Traffic)-[:LOCATED_IN]->(c:County)
RETURN path;

// Query B: Top High-Risk Highway Corridors Ranked by Cumulative Severity Score
MATCH (a:Accident)-[r:IMPACTS_TRAFFIC]->(t:Traffic)-[:LOCATED_IN]->(c:County)
RETURN t.road_highway AS highway,
       c.name AS county,
       t.traffic_density_tier AS traffic_tier,
       COUNT(a) AS incident_count,
       SUM(a.total_dead) AS total_fatalities,
       SUM(CASE WHEN r.severity_rating = 'severe' THEN 1 ELSE 0 END) AS severe_impacts,
       ROUND(AVG(r.severity_score), 2) AS avg_severity_score
ORDER BY total_fatalities DESC, severe_impacts DESC
LIMIT 10;

// Query C: County-Level Multi-Hop Risk & Blackspot Aggregation
MATCH (a:Accident)-[r:IMPACTS_TRAFFIC]->(t:Traffic)-[:LOCATED_IN]->(c:County)
RETURN c.name AS county,
       COUNT(DISTINCT t) AS affected_highways,
       COUNT(a) AS total_accidents,
       SUM(a.total_dead) AS total_deaths,
       COLLECT(DISTINCT a.accident_spot)[0..5] AS sample_blackspots
ORDER BY total_deaths DESC
LIMIT 10;

