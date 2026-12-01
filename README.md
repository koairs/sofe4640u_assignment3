# Red Lobster Orders

A Flutter food ordering application for SOFE 4640U (Assignment 3). 
Plan your daily seafood order within a budget and save it to a local SQLite database.

## Features

- **Menu:** 24 seeded food items with costs, loaded after install
- **Plan Order:** enter a budget, pick a date and choose items. Selections going over target are blocked
- **Save plans:** store the date, budget and selected items as an order plan (one per date)
- **Saved Plans:** look up a plan by date, and view all plans, newest first
- **Add, edit and delete:** for both food items and order plans

## Tech

- Flutter / Dart
- `sqflite` (local SQLite) and `path`

## Project structure

```
lib/
  main.dart               app entry point
  theme.dart              colours, theme and logo
  models/                 FoodItem, OrderPlan
  database/               DatabaseHelper (tables, seeding, queries)
  screens/                menu, plan order, saved plans, dialogs, navigation
  utils/                  cost and date formatting helpers
```

## Database

| Table | Columns |
|---|---|
| `food_items` | `id`, `name`, `cost` |
| `order_plans` | `id`, `date` (unique, `yyyy-MM-dd`), `target_cost`, `item_ids` (JSON list of item ids) |

## Author

Kaira Subramaniam, 100920227
