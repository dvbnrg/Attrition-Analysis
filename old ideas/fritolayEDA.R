# install.packages(c("readr", "dplyr"))
library(readr)
library(dplyr)

# Read in Data and peek at it

fritolaydf <- read_csv("CaseStudy1-data.csv")
# colnames(fritolaydf)
glimpse(fritolaydf)

# Make Plots of each:

# Department vs Attrition

# Age vs Attrition

# Education vs Attrition

# Education Field vs Attrition

# Percent Salary Hike vs Attrition

# Standard Hours vs Attrition

# Stock Option Level + Percent Salary Hike + Monthly Income vs Attrition

# WorkLife Balance vs Attrition

# Overtime vs Attrition

# MonthlyIncome, HourlyRate, DailyRate, MonthlyRate, and PercentSalaryHike vs Attrition

# JobSatisfaction, EnvironmentSatisfaction, RelationshipSatisfaction (with manager), and WorkLifeBalance vs Attrition

# TotalWorkingYears, YearsAtCompany, YearsInCurrentRole, YearsSinceLastPromotion, and YearsWithCurrManage vs Attrition

# JobRole, Department, and JobLevel vs Attrition

# DistanceFromHome vs Attrition

# Years Since Last Promotion vs Attrition