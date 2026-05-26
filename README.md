# Converting Data Between 2011 and 2021/22 Census Areas

Laurence Rowley-Abel, University of Edinburgh (lrowley@ed.ac.uk)

This code produces weights to convert data between:

* 2011 LSOAs &harr; 2021 LSOAs in England and Wales
* 2011 Data Zones &harr; 2022 Data Zones in Scotland

Despite there being some existing 'best-fit' lookups between 2011 and 2021/2022 census areas, these have significant limitations:

* not necessarily a consistent method used across England, Wales and Scotland
* do not go in both directions (old &harr; new)

This code solves these issues by using a consistent method across each nation to calculate weights to convert data between areas in both directions. The resultant lookups can be found in the `Output` folder. There is also some example code that shows how to use the lookups to convert data in the `Code` folder.

> [!WARNING]
>
> Note: these are not one-to-one lookups - areas of one type can be matched to multiple areas of another type. The weights should be used to calculate population-weighted means, rather than assigning values directly.
>
> Note: this method provides approximate conversions - due to changes in the census areas over time (splits, merges etc.), there is no perfect match. Due care should be taken and in some cases re-calculating the data completely based on consistent, smaller geographies may be required.





<p align="center">
  <img src="Plots/Introduction Plot.png" style="width: 50%;">
</p>



## Outputs

| Output File                                                  | Usage                                                        |
| ------------------------------------------------------------ | ------------------------------------------------------------ |
| LSOA 2011 to LSOA 2021 Lookup with Weights - England and Wales.csv | Creating population-weighted values of a 2011 LSOA variable for 2021 LSOAs |
| Data Zone 2011 to Data Zone 2022 Lookup with Weights - Scotland.csv | Creating population-weighted values of a 2011 Data Zone variable for 2022 Data Zones |
| LSOA 2021 to LSOA 2011 Lookup with Weights - England and Wales.csv | Creating population-weighted values of a 2021 LSOA variable for 2011 LSOAs |
| Data Zone 2022 to Data Zone 2011 Lookup with Weights - Scotland.csv | Creating population-weighted values of a 2022 Data Zone variable for 2011 Data Zones |



## Method

The below outlines the method used to assign 2011 census areas to 2021/2022 census areas and then calculate the weights. The same method is used in reverse for creating the lookups in the opposite direction. For simplicity, we use the term 'LSOA' to refer to both English/Welsh LSOAs and Scottish Data Zones.

1. Join 2011 Output Areas to the 2021 LSOAs based on whether the population-weighted centroid of the 2011 Output Area falls within the 2021 LSOA boundary <sup>*</sup>
2. Merge in the 2011 population for each of the joined Output Areas
3. Merge in the 2011 LSOA for each of the joined Output Areas
4. For each 2021 LSOA - 2011 LSOA pair, calculate the total population of the intersecting 2011 Output Areas, which we call the cross-over population
5. For each 2021 LSOA, calculate the total population from the all of the intersecting 2011 Output Areas (regardless of which 2011 LSOA it comes from), which we call the 2021 LSOA's reconstructed 2011 population
6. For each 2021 LSOA - 2011 LSOA pair, the weight is calculated as the cross-over population divided by the 2021 LSOA's reconstructed 2011 population
7. Using these weights ($w$), for a variable measured for 2011 LSOAs ($x$), we can then calculate the population-weighted mean for the 2021 LSOA ($\overline{x}_w$) as:

$$
\overline{x}_w = \frac{\sum w*x}{\sum w}
$$

<sup>*</sup> A small number of LSOAs (157 in England and Wales, 132 in Scotland) have no 2011 Output Area centroid within them. For these, the join is based on whether the LSOA and Output Area boundaries intersect, rather than based on the centroids.



## Illustrative example

This example illustrates the process for a single case, where two 2011 LSOAs have been merged into a single 2021 LSOA. For plotting purposes, the generalised boundaries have been used, but in the code itself the full resolution boundaries are used.

1) Start with the 2021 LSOA and the 2011 Output Areas with their population-weighted centroids

   <p align="center">
     <img src="Plots/Plot1.png" style = "width: 100%;">
   </p>
   
   

2. Look at which 2011 Output Areas have population-weighted centroids that intersect with the 2021 LSOA

   <p align="center">
     <img src="Plots/Plot2.png" style = "width: 60%;">
   </p>

3. Select only the intersecting 2011 Output Areas

   <p align="center">
     <img src="Plots/Plot3.png" style = "width: 60%;">
   </p>

   

4. Assign the intersecting 2011 Output Areas to their 2011 LSOA

<p align="center">
  <img src="Plots/Plot4.png" style = "width: 60%;">
</p>

5. Calculate the sum of the 2011 Output Area populations within each 2011 LSOA (i.e. the cross-over population), and the sum of the 2011 Output Area populations within the whole 2021 LSOA (i.e. the reconstructed 2011 population)

<p align="center">
  <img src="Plots/Plot5.png" style = "width: 60%;">
</p>



6. Calculate the weight as the cross-over population divided by the reconstructed 2011 population



<p align="center">
  <img src="Plots/Plot6.png" style = "width: 60%;">
</p

7. Using these weights ($w$), for a variable measured for 2011 LSOAs ($x$), we can then calculate the population-weighted mean for the 2021 LSOA ($\overline{x}_w$) as:

$$
\overline{x}_w = \frac{\sum w*x}{\sum w}
$$

<p align="center">
  <img src="Plots/Plot7.png" style = "width: 60%;">
</p>

## Data

This repository contains boundary shapefiles, centroid shapefiles, lookup files and census data provided by the Office for National Statistics and National Records of Scotland. They are reproduced here under the Open Government Licence.

For English and Welsh LSOA/Output Area boundaries, centroids, lookups and census data:

> [!Note]
>
> Source: Office for National Statistics licensed under the Open Government Licence v.3.0
>
> Contains OS data © Crown copyright and database right 2026

For Scottish Data Zone/Output Area boundaries, centroids, lookups and census data:

> [!NOTE]
>
> Contains NRS data © Crown copyright and database right 2026
>
> Contains Ordnance Survey data © Crown copyright and database right 2026
