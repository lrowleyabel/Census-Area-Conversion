
#### EXAMPLE CONVERSION ####

# Laurence Rowley-Abel, University of Edinburgh
# lrowley@ed.ac.uk

# This code provides a template for converting 2011 LSOA data to 2021 LSOAs using the generated lookup files

library(dplyr)

setwd(".")
rm(list = ls())

# Create some example data for 2011 LSOAs
example_df<- data.frame(LSOA11CD = c("E01028040", "E01028041", "E01017389", "E01017390", "E01017388", "E01017425"), 
                        example_x = c(10, 2, 33, 15, 3, 21))

# Read in the 2011 LSOA to 2021 LSOA lookup
lookup<- read.csv("../Output/LSOA 2011 to LSOA 2021 Lookup with Weights - England and Wales.csv")

# Join the lookup to the data
example_df<- left_join(example_df, lookup, by = "LSOA11CD")

# Multiple the variable x by the weights
example_df<- example_df%>%
  mutate(weighted_x = example_x*cross_over_weight)

# Sum the weighted values of x within a 2021 LSOA
population_weighted_means<- example_df%>%
  group_by(LSOA21CD)%>%
  summarise(summed_weighted_x = sum(weighted_x))%>%
  ungroup()

# Calculate the sum of the weights within a 2021 LSOA (this should always be 1)
summed_weights<- example_df%>%
  group_by(LSOA21CD)%>%
  summarise(summed_weights = sum(cross_over_weight))%>%
  ungroup()

# Join the summed weights to the summed weighted values of x
population_weighted_means<- left_join(population_weighted_means, summed_weights, by = "LSOA21CD")

# Calculate the population-weighted mean by dividing the summed weighted values of x by the summed weights
# This is not actually necessary, since the summed weights equal 1, but in applications weights may not sum to 1
population_weighted_means<- population_weighted_means%>%
  mutate(population_weighted_mean_x = summed_weighted_x/summed_weights)
