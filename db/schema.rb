# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_11_09_000100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "activities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "title_id", null: false
    t.datetime "start_time", null: false
    t.datetime "end_time"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "comment"
    t.string "sentiment"
    t.index ["end_time"], name: "index_activities_on_end_time"
    t.index ["start_time"], name: "index_activities_on_start_time"
    t.index ["title_id"], name: "index_activities_on_title_id"
    t.index ["user_id"], name: "index_activities_on_user_id"
  end

  create_table "goal_actions", force: :cascade do |t|
    t.bigint "goal_id", null: false
    t.string "title", null: false
    t.text "url"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["goal_id"], name: "index_goal_actions_on_goal_id"
  end

  create_table "goal_links", force: :cascade do |t|
    t.bigint "goal_id", null: false
    t.string "title", null: false
    t.text "url", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["goal_id"], name: "index_goal_links_on_goal_id"
  end

  create_table "goals", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "start_date", null: false
    t.integer "days_count", null: false
    t.string "prize_image"
    t.boolean "archived", default: false, null: false
    t.boolean "prize_earned", default: false, null: false
    t.boolean "prize_claimed", default: false, null: false
    t.string "title", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "goal_type", default: "days", null: false
    t.integer "target_hours"
    t.integer "min_minutes_per_day", default: 0
    t.string "weekdays", default: ["mon", "tue", "wed", "thu", "fri", "sat", "sun"], array: true
    t.text "notes"
    t.integer "target_count"
    t.jsonb "counter_values", default: {}
    t.date "rest_dates", default: [], array: true
    t.date "excluded_rest_dates", default: [], array: true
    t.index ["archived"], name: "index_goals_on_archived"
    t.index ["counter_values"], name: "index_goals_on_counter_values", using: :gin
    t.index ["start_date"], name: "index_goals_on_start_date"
    t.index ["user_id"], name: "index_goals_on_user_id"
  end

  create_table "steps", force: :cascade do |t|
    t.bigint "todo_id", null: false
    t.string "title", null: false
    t.boolean "completed", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["todo_id", "completed"], name: "index_steps_on_todo_id_and_completed"
    t.index ["todo_id", "position"], name: "index_steps_on_todo_id_and_position"
    t.index ["todo_id"], name: "index_steps_on_todo_id"
  end

  create_table "title_users", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "user_id", null: false
    t.string "color", default: "#3B82F6", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "sentiment"
    t.integer "goal_time"
    t.string "encrypted_id"
    t.index ["encrypted_id"], name: "index_title_users_on_encrypted_id", unique: true
    t.index ["title_id", "user_id"], name: "index_title_users_on_title_id_and_user_id", unique: true
    t.index ["title_id"], name: "index_title_users_on_title_id"
    t.index ["user_id"], name: "index_title_users_on_user_id"
  end

  create_table "titles", force: :cascade do |t|
    t.string "text", null: false
    t.integer "usage_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["text"], name: "index_titles_on_text", unique: true
  end

  create_table "todos", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.boolean "completed", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "deferred", default: false, null: false
    t.boolean "deleted", default: false, null: false
    t.index ["user_id", "completed"], name: "index_todos_on_user_id_and_completed"
    t.index ["user_id", "deferred"], name: "index_todos_on_user_id_and_deferred"
    t.index ["user_id", "deleted"], name: "index_todos_on_user_id_and_deleted"
    t.index ["user_id", "position"], name: "index_todos_on_user_id_and_position"
    t.index ["user_id"], name: "index_todos_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "encrypted_id"
    t.text "notes"
    t.boolean "share_enabled", default: false, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["encrypted_id"], name: "index_users_on_encrypted_id", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["share_enabled"], name: "index_users_on_share_enabled"
  end

  add_foreign_key "activities", "titles"
  add_foreign_key "activities", "users"
  add_foreign_key "goal_actions", "goals"
  add_foreign_key "goal_links", "goals"
  add_foreign_key "goals", "users"
  add_foreign_key "steps", "todos"
  add_foreign_key "title_users", "titles"
  add_foreign_key "title_users", "users"
  add_foreign_key "todos", "users"
end
