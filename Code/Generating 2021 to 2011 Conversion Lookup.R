
#### GENERATING 2021 TO 2011 LSOA CONVERSION LOOKUP ####

# Laurence Rowley-Abel, University of Edinburgh
# lrowley@ed.ac.uk


# This file creates a lookup for converting 2021 LSOA data to 2011 LSOAs (for England/Wales) and for converting 2022 Data Zone data to 2011 Data Zones (for Scotland).

# For each 2011 LSOA, the lookup lists every 2021 LSOA that has cross-over and provides the population of the 2021 LSOA that is within the 2011 LSOA (based on output area centroids), which we call the cross-over population.
# It also provides a weight to be used for calculating population-weighted means, which is the cross-over population divided by the 2011 LSOA's reconstructed 2021 population.

# The method used is:
# 1. Join 2021 Output Areas to the 2011 LSOAs based on whether the population-weighted centroid of the 2021 Output Area falls within the 2011 LSOA
# 2. Merge in the 2021 population for each of the matching Output Areas
# 3. Join in the 2021 LSOA for each of the matching Output Areas
# 4. For each 2011 LSOA - 2021 LSOA pair, calculate the total population of the intersecting 2021 Output Areas, which we call the cross-over population
# 5. For each 2011 LSOA, calculate the total population from the all of the intersecting 2021 Output Areas (regardless of which 2021 LSOA it comes from), which we call the 2011 LSOA's reconstructed 2021 population
# 6. For each 2011 LSOA - 2021 LSOA pair, calculate the weight as the cross-over population divided by the 2011 LSOA's reconstructed 2021 population

# The same method is used for Scottish Data Zones.

library(sf)
library(dplyr)
library(ggplot2)

rm(list = ls())
setwd(".")


##### England and Wales ####


# Read in the 2011 LSOA boundaries
lsoas<- read_sf("../Data/Boundaries/England and Wales/LSOA 2011 Boundaries/LSOA_2011_EW_BFC_V3.shp")

# Select the relevant variables
lsoas<- lsoas%>%
  select(LSOA11CD, geometry)

# Read in the 2021 Output Area population-weighted centroids
oa_centroids<- read_sf("../Data/Centroids/England and Wales/Output Area 2021 Population-Weighted Centroids/Output_Areas_(December_2021)_EW_Population_Weighted_Centroids_(V4)_.shp")

# Select the relevant variables
oa_centroids<- oa_centroids%>%
  select(OA21CD, geometry)

# Check the OA centroids and the LSOA boundaries have the same CRS
st_crs(lsoas) == st_crs(oa_centroids)

# Join the OA centroids to the LSOA boundaries based on whether the population-weighted centroid of the OA falls within the boundary of the LSOA
lsoas<- st_join(lsoas, oa_centroids, join = st_intersects)

# Check for 2011 LSOAs that were not matched with any 2021 Output Area
lsoas%>%
  st_drop_geometry()%>%
  filter(is.na(OA21CD))%>%
  nrow()

# Select the relevant variables
lsoas<- lsoas%>%
  select(LSOA11CD, OA21CD, geometry)%>%
  st_drop_geometry()

# Read in the 2021 Output Area population
oa_population<- read.csv("../Data/Population Data/England and Wales/Output Area 2021 Usual Resident Population.csv")

# Join the 2021 OA population to the 2011 LSOAs
lsoas<- left_join(lsoas, oa_population%>%
                    select(OA21CD, population), by = "OA21CD")

# Read in the 2021 Output Area to 2021 LSOA lookup
oa_2021_lsoa_2021<- read.csv("../Data/Lookups/England and Wales/2021 Output Areas to 2021 LSOAs Lookup.csv")

# Join the lookup to the data
lsoas<- left_join(lsoas, oa_2021_lsoa_2021, by = "OA21CD")

# Calculate the cross-over population for each 2011 LSOA - 2021 LSOA pair
lsoa_lookup<- lsoas%>%
  group_by(LSOA11CD, LSOA21CD)%>%
  summarise(cross_over_population = sum(population))%>%
  ungroup()

# Calculate the 2011 LSOAs' reconstructed 2021 population
lsoa_reconstructed_populations<- lsoas%>%
  group_by(LSOA11CD)%>%
  summarise(reconstructed_2021_population = sum(population))%>%
  ungroup()

# Join the reconstructed 2021 population to the lookup
lsoa_lookup<- left_join(lsoa_lookup, lsoa_reconstructed_populations, by = "LSOA11CD")

# Calculate the cross-over weight
lsoa_lookup<- lsoa_lookup%>%
  mutate(cross_over_weight = cross_over_population/reconstructed_2021_population)

# Re-order the variables
lsoa_lookup<- lsoa_lookup%>%
  select(LSOA21CD, LSOA11CD, cross_over_population, reconstructed_2021_population, cross_over_weight)

# Save the lookup with weights
write.csv(lsoa_lookup, "../Output/LSOA 2021 to LSOA 2011 Lookup with Weights - England and Wales.csv", row.names = F)




##### Scotland ####


# Clear the environment
rm(list = ls())

# Read in the 2011 Data Zone boundaries
data_zones<- read_sf("../Data/Boundaries/Scotland/Data Zone 2011 Boundaries/SG_DataZone_Bdry_2011.shp")

# Select and rename the relevant variables
data_zones<- data_zones%>%
  rename(DZ11CD = DataZone,
         DZ11NM = Name)%>%
  select(DZ11CD, DZ11NM, geometry)


# Read in the 2022 Output Area population-weighted centroids
oa_centroids<- read_sf("../Data/Centroids/Scotland/Output Area 2022 Population-Weighted Centroids/OutputArea2022_PWC.shp")

# Select and rename the relevant variables
oa_centroids<- oa_centroids%>%
  rename(OA22CD = code)%>%
  select(OA22CD, geometry)

# Check the Output Area centroids and the Data Zone boundaries have the same CRS
st_crs(data_zones) == st_crs(oa_centroids)

# Join the Output Area centroids to the Data Zone boundaries using a spatial join
data_zones<- st_join(data_zones, oa_centroids, join = st_intersects)

# Check for 2011 Data Zones that were not matched to any Output Area
data_zones%>%
  st_drop_geometry()%>%
  filter(is.na(OA22CD))%>%
  nrow()

# There are 4 2011 Data Zoness that have no 2022 Output Area centroids in them. For these, we will match the Data Zone to the Output Areas based on whether the boundaries intersect

# Create an object with just the unmatched Data Zones
data_zones_no_centroid<- data_zones%>%
  filter(is.na(OA22CD))%>%
  select(-OA22CD)

# Read in the 2022 Output Area boundaries
oa_boundaries<- read_sf("../Data/Boundaries/Scotland/Output Area 2022 Boundaries/OutputArea2022_MHW.shp")

# Rename and select the relevant variables
oa_boundaries<- oa_boundaries%>%
  rename(OA22CD = code)%>%
  select(OA22CD, geometry)

# Check the OA boundaries and the Data Zone boundaries have the same CRS
st_crs(data_zones) == st_crs(oa_boundaries)

# Join the 2022 Output Areas to the unmatched 2011 Data Zones based on whether the boundaries intersect
data_zones_no_centroid<- st_join(data_zones_no_centroid, oa_boundaries, join = st_intersects)

# Replace the unmatched Data Zoness in the main data with the matched Data Zones
data_zones<- data_zones%>%
  filter(!DZ11CD %in% data_zones_no_centroid$DZ11CD)

data_zones<- rbind(data_zones, data_zones_no_centroid)

# Check for 2011 Data Zones that were not matched to any Output Area
data_zones%>%
  st_drop_geometry()%>%
  filter(is.na(OA22CD))%>%
  nrow()

# Read in the 2022 Output Area population
oa_population<- read.csv("../Data/Population Data/Scotland/Output Areas 2022 Usual Resident Population.csv")

# Join the 2022 Output Area population to the 2011 Data Zones
data_zones<- left_join(data_zones, oa_population%>%
                         select(OA22CD, population), by = "OA22CD")

# Read in the 2022 Output Area to 2022 Data Zone lookup
oa_2022_data_zone_2022<- read.csv("../Data/Lookups/Scotland/2022 Output Areas to 2022 Data Zones Lookup.csv")

# Join the lookup to the data
data_zones<- left_join(data_zones, oa_2022_data_zone_2022, by = "OA22CD")

# Calculate the cross-over population for each 2011 Data Zone - 2022 Data Zone pair
data_zone_lookup<- data_zones%>%
  st_drop_geometry()%>%
  group_by(DZ11CD, DZ22CD)%>%
  summarise(cross_over_population = sum(population))%>%
  ungroup()

# Calculate the 2011 data_zones' reconstructed 2022 population
data_zone_reconstructed_populations<- data_zones%>%
  st_drop_geometry()%>%
  group_by(DZ11CD)%>%
  summarise(reconstructed_2022_population = sum(population))%>%
  ungroup()

# Join the reconstructed 2022 population to the lookup
data_zone_lookup<- left_join(data_zone_lookup, data_zone_reconstructed_populations, by = "DZ11CD")

# Calculate the cross-over weight
data_zone_lookup<- data_zone_lookup%>%
  mutate(cross_over_weight = cross_over_population/reconstructed_2022_population)

# Re-order the variables
data_zone_lookup<- data_zone_lookup%>%
  select(DZ22CD, DZ11CD, cross_over_population, reconstructed_2022_population, cross_over_weight)

# Save the lookup with weights
write.csv(data_zone_lookup, "../Output/Data Zone 2022 to Data Zone 2011 Lookup with Weights - Scotland.csv", row.names = F)

