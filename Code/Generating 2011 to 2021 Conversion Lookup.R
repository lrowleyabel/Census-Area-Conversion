
#### GENERATING 2011 TO 2021 LSOA CONVERSION LOOKUP ####

# Laurence Rowley-Abel, University of Edinburgh
# lrowley@ed.ac.uk


# This file creates a lookup for converting 2011 LSOA data to 2021 LSOAs (for England/Wales) and for converting 2011 Data Zone data to 2022 Data Zones (for Scotland).

# For each 2021 LSOA, the lookup lists every 2011 LSOA that has cross-over and provides the population of the 2011 LSOA that is within the 2021 LSOA (based on output area centroids), which we call the cross-over population.
# It also provides a weight to be used for calculating population-weighted means, which is the cross-over population divided by the 2021 LSOA's reconstructed 2011 population.

# The method used is:
# 1. Join 2011 Output Areas to the 2021 LSOAs based on whether the population-weighted centroid of the 2011 Output Area falls within the 2021 LSOA
# 2. Merge in the 2011 population for each of the matching Output Areas
# 3. Join in the 2011 LSOA for each of the matching Output Areas
# 4. For each 2021 LSOA - 2011 LSOA pair, calculate the total population of the intersecting 2011 Output Areas, which we call the cross-over population
# 5. For each 2021 LSOA, calculate the total population from the all of the intersecting 2011 Output Areas (regardless of which 2011 LSOA it comes from), which we call the 2021 LSOA's reconstructed 2011 population
# 6. For each 2021 LSOA - 2011 LSOA pair, calculate the weight as the cross-over population divided by the 2021 LSOA's reconstructed 2011 population

# The same method is used for Scottish Data Zones.

library(sf)
library(dplyr)
library(ggplot2)

rm(list = ls())
setwd(".")


##### England and Wales ####


# Read in the 2021 LSOA boundaries
lsoas<- read_sf("../Data/Boundaries/England and Wales/LSOA 2021 Boundaries/LSOA_2021_EW_BFC_V10.shp")

# Select the relevant variables
lsoas<- lsoas%>%
  select(LSOA21CD, geometry)

# Read in the 2011 Output Area population-weighted centroids
oa_centroids<- read_sf("../Data/Centroids/England and Wales/Output Area 2011 Population-Weighted Centroids/OA_2011_EW_PWC.shp")

# Select the relevant variables
oa_centroids<- oa_centroids%>%
  select(OA11CD, geometry)

# Check the OA centroids and the LSOA boundaries have the same CRS
st_crs(lsoas) == st_crs(oa_centroids)

# Join the OA centroids to the LSOA boundaries based on whether the populationweighted centroid of the OA falls within the boundary of the LSOA
lsoas<- st_join(lsoas, oa_centroids, join = st_intersects)

# Check for 2021 LSOAs that were not matched with any 2011 Output Area
lsoas%>%
  st_drop_geometry()%>%
  filter(is.na(OA11CD))%>%
  nrow()

# There are 157 2021 LSOAs that have no 2011 Output Area centroids in them. For these, we will match the LSOA to the Output Areas based on whether the boundaries intersect

# Create an object with just the unmatched LSOAs
lsoas_no_centroid<- lsoas%>%
  filter(is.na(OA11CD))%>%
  select(-OA11CD)

# Read in the 2011 Output Area boundaries
oa_boundaries<- read_sf("../Data/Boundaries/England and Wales/Output Area 2011 Boundaries/OA_2011_EW_BFC.shp")

# Select the relevant variables
oa_boundaries<- oa_boundaries%>%
  select(OA11CD, geometry)

# Check the OA boundaries and the LSOA boundaries have the same CRS
st_crs(lsoas) == st_crs(oa_boundaries)

# Join the 2011 Output Areas to the unmatched 2021 LSOAs based on whether the boundaries intersect
lsoas_no_centroid<- st_join(lsoas_no_centroid, oa_boundaries, join = st_intersects)

# Replace the unmatched LSOAs in the main data with the matched LSOAs
lsoas<- lsoas%>%
  filter(!LSOA21CD %in% lsoas_no_centroid$LSOA21CD)

lsoas<- rbind(lsoas, lsoas_no_centroid)

# Check for LSOAs with no matching OA
lsoas%>%
  st_drop_geometry()%>%
  filter(is.na(OA11CD))

# Select the relevant variables
lsoas<- lsoas%>%
  select(LSOA21CD, OA11CD, geometry)%>%
  st_drop_geometry()

# Read in the 2011 Output Area population
oa_population<- read.csv("../Data/Population Data/England and Wales/Output Area 2011 Usual Resident Population.csv")

# Join the 2011 OA population to the 2021 LSOAs
lsoas<- left_join(lsoas, oa_population%>%
                    select(OA11CD, population), by = "OA11CD")

# Read in the 2011 Output Area to 2011 LSOA lookup
oa_2011_lsoa_2011<- read.csv("../Data/Lookups/England and Wales/2011 Output Areas to 2011 LSOAs Lookup.csv")

# Join the lookup to the data
lsoas<- left_join(lsoas, oa_2011_lsoa_2011, by = "OA11CD")

# Calculate the cross-over population for each 2021 LSOA - 2011 LSOA pair
lsoa_lookup<- lsoas%>%
  group_by(LSOA21CD, LSOA11CD)%>%
  summarise(cross_over_population = sum(population))%>%
  ungroup()

# Calculate the 2021 LSOAs' reconstructed 2011 population
lsoa_reconstructed_populations<- lsoas%>%
  group_by(LSOA21CD)%>%
  summarise(reconstructed_2011_population = sum(population))%>%
  ungroup()

# Join the reconstructed 2011 population to the lookup
lsoa_lookup<- left_join(lsoa_lookup, lsoa_reconstructed_populations, by = "LSOA21CD")

# Calculate the cross-over weight
lsoa_lookup<- lsoa_lookup%>%
  mutate(cross_over_weight = cross_over_population/reconstructed_2011_population)

# Re-order the variables
lsoa_lookup<- lsoa_lookup%>%
  select(LSOA11CD, LSOA21CD, cross_over_population, reconstructed_2011_population, cross_over_weight)

# Save the lookup with weights
write.csv(lsoa_lookup, "../Output/LSOA 2011 to LSOA 2021 Lookup with Weights - England and Wales.csv", row.names = F)




##### Scotland ####


# Clear the environment
rm(list = ls())

# Read in the 2022 Data Zone boundaries
data_zones<- read_sf("../Data/Boundaries/Scotland/Data Zone 2022 Boundaries/SG_DataZone_Bdry_2022.shp")

# Select and rename the relevant variables
data_zones<- data_zones%>%
  rename(DZ22CD = dzcode,
         DZ22NM = dzname)%>%
  select(DZ22CD, DZ22NM, geometry)


# Read in the 2011 Output Area population-weighted centroids
oa_centroids<- read_sf("../Data/Centroids/Scotland/Output Area 2011 Population-Weighted Centroids/OutputArea2011_PWC.shp")

# Select and rename the relevant variables
oa_centroids<- oa_centroids%>%
  rename(OA11CD = code)%>%
  select(OA11CD, geometry)

# Check the Output Area centroids and the Data Zone boundaries have the same CRS
st_crs(data_zones) == st_crs(oa_centroids)

# Join the Output Area centroids to the Data Zone boundaries using a spatial join
data_zones<- st_join(data_zones, oa_centroids, join = st_intersects)

# Check for 2022 Data Zones that were not matched to any Output Area
data_zones%>%
  st_drop_geometry()%>%
  filter(is.na(OA11CD))%>%
  nrow()

# There are 132 2022 Data Zoness that have no 2011 Output Area centroids in them. For these, we will match the Data Zone to the Output Areas based on whether the boundaries intersect

# Create an object with just the unmatched Data Zones
data_zones_no_centroid<- data_zones%>%
  filter(is.na(OA11CD))%>%
  select(-OA11CD)

# Read in the 2011 Output Area boundaries
oa_boundaries<- read_sf("../Data/Boundaries/Scotland/Output Area 2011 Boundaries/OutputArea2011_MHW.shp")

# Rename and select the relevant variables
oa_boundaries<- oa_boundaries%>%
  rename(OA11CD = code)%>%
  select(OA11CD, geometry)

# Check the OA boundaries and the Data Zone boundaries have the same CRS
st_crs(data_zones) == st_crs(oa_boundaries)

# Join the 2011 Output Areas to the unmatched 2022 Data Zones based on whether the boundaries intersect
data_zones_no_centroid<- st_join(data_zones_no_centroid, oa_boundaries, join = st_intersects)

# Replace the unmatched Data Zoness in the main data with the matched Data Zones
data_zones<- data_zones%>%
  filter(!DZ22CD %in% data_zones_no_centroid$DZ22CD)

data_zones<- rbind(data_zones, data_zones_no_centroid)

# Check for 2022 Data Zones that were not matched to any Output Area
data_zones%>%
  st_drop_geometry()%>%
  filter(is.na(OA11CD))%>%
  nrow()

# Read in the 2011 Output Area population
oa_population<- read.csv("../Data/Population Data/Scotland/Output Areas 2011 Usual Resident Population.csv")

# Join the 2011 Output Area population to the 2022 Data Zones
data_zones<- left_join(data_zones, oa_population%>%
                    select(OA11CD, population), by = "OA11CD")

# Read in the 2011 Output Area to 2011 Data Zone lookup
oa_2011_data_zone_2011<- read.csv("../Data/Lookups/Scotland/2011 Output Areas to 2011 Data Zones Lookup.csv")

# Join the lookup to the data
data_zones<- left_join(data_zones, oa_2011_data_zone_2011, by = "OA11CD")

# Calculate the cross-over population for each 2022 Data Zone - 2011 Data Zone pair
data_zone_lookup<- data_zones%>%
  st_drop_geometry()%>%
  group_by(DZ22CD, DZ11CD)%>%
  summarise(cross_over_population = sum(population))%>%
  ungroup()

# Calculate the 2022 data_zones' reconstructed 2011 population
data_zone_reconstructed_populations<- data_zones%>%
  st_drop_geometry()%>%
  group_by(DZ22CD)%>%
  summarise(reconstructed_2011_population = sum(population))%>%
  ungroup()

# Join the reconstructed 2011 population to the lookup
data_zone_lookup<- left_join(data_zone_lookup, data_zone_reconstructed_populations, by = "DZ22CD")

# Calculate the cross-over weight
data_zone_lookup<- data_zone_lookup%>%
  mutate(cross_over_weight = cross_over_population/reconstructed_2011_population)

# Re-order the variables
data_zone_lookup<- data_zone_lookup%>%
  select(DZ11CD, DZ22CD, cross_over_population, reconstructed_2011_population, cross_over_weight)

# Save the lookup with weights
write.csv(data_zone_lookup, "../Output/Data Zone 2011 to Data Zone 2022 Lookup with Weights - Scotland.csv", row.names = F)

