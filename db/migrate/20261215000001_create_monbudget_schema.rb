class CreateMonbudgetSchema < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string  :name, null: false
      t.string  :email
      t.string  :phone
      t.string  :password_digest, null: false
      t.string  :pin_digest
      t.boolean :admin, null: false, default: false
      t.boolean :blocked, null: false, default: false
      t.timestamps
    end
    add_index :users, :email, unique: true, where: "email IS NOT NULL"
    add_index :users, :phone, unique: true, where: "phone IS NOT NULL"

    # user_id NULL = catégorie "par défaut" gérée par l'administrateur (EF5, EF14)
    create_table :categories do |t|
      t.references :user, foreign_key: { on_delete: :cascade }
      t.string  :name, null: false
      t.string  :kind, null: false, default: "expense" # expense | income
      t.string  :icon, null: false, default: "💳"
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :categories, [:user_id, :kind, :name], unique: true

    create_table :wallets do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.string :kind, null: false, default: "cash" # cash | mobile_money | bank
      t.timestamps
    end

    create_table :recurring_operations do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :category, null: false, foreign_key: true
      t.references :wallet, foreign_key: { on_delete: :nullify }
      t.string  :kind, null: false
      t.bigint  :amount, null: false
      t.string  :note
      t.string  :frequency, null: false, default: "monthly" # weekly | monthly
      t.date    :next_on, null: false
      t.integer :anchor_day
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    create_table :operations do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :category, null: false, foreign_key: true
      t.references :wallet, foreign_key: { on_delete: :nullify }
      t.references :recurring_operation, foreign_key: { on_delete: :nullify }
      t.string :kind, null: false # expense | income
      t.bigint :amount, null: false
      t.date   :occurred_on, null: false
      t.string :note
      t.timestamps
    end
    add_index :operations, [:user_id, :occurred_on]
    add_check_constraint :operations, "amount > 0", name: "operations_amount_positive"

    create_table :budgets do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :category, null: false, foreign_key: { on_delete: :cascade }
      t.bigint :limit_amount, null: false
      t.timestamps
    end
    add_index :budgets, [:user_id, :category_id], unique: true

    # RG5 : une seule alerte par seuil et par mois
    create_table :budget_alerts do |t|
      t.references :budget, null: false, foreign_key: { on_delete: :cascade }
      t.date    :month, null: false
      t.integer :threshold, null: false
      t.timestamps
    end
    add_index :budget_alerts, [:budget_id, :month, :threshold], unique: true

    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string   :message, null: false
      t.datetime :read_at
      t.timestamps
    end

    create_table :savings_goals do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.bigint :target_amount, null: false
      t.bigint :saved_amount, null: false, default: 0
      t.date   :target_date
      t.timestamps
    end

    create_table :transfers do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :from_wallet, null: false, foreign_key: { to_table: :wallets }
      t.references :to_wallet, null: false, foreign_key: { to_table: :wallets }
      t.bigint :amount, null: false
      t.date   :occurred_on, null: false
      t.string :note
      t.timestamps
    end
  end
end
