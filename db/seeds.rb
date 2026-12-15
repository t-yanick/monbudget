# Données de départ : bin/rails db:seed
puts "Catégories par défaut…"
Category::DEFAULTS.each_with_index do |row, i|
  Category.find_or_create_by!(user_id: nil, kind: row[:kind], name: row[:name]) do |c|
    c.icon = row[:icon]
    c.position = i
  end
end

puts "Administrateur…"
admin = User.find_or_initialize_by(email: "admin@monbudget.cm")
if admin.new_record?
  admin.assign_attributes(name: "Administrateur", password: "Admin2026", admin: true)
  admin.save!
end

puts "Compte de démonstration…"
demo = User.find_by(email: "demo@monbudget.cm")
unless demo
  demo = User.create!(name: "Awa Ngono", email: "demo@monbudget.cm", phone: "690000000", password: "Demo2026")
  cat = ->(name) { demo.categories.find_by!(name: name) }
  wallet = ->(name) { demo.wallets.find_by!(name: name) }
  today = Date.current

  3.downto(0) do |m|
    month = (today << m).beginning_of_month
    day = ->(d) { [month + (d - 1), today].min }
    demo.operations.create!(kind: "income", amount: 200_000, category: cat.("Salaire"), wallet: wallet.("Banque"), note: "Salaire", occurred_on: day.(1))
    demo.operations.create!(kind: "income", amount: 35_000 + m * 5_000, category: cat.("Vente"), wallet: wallet.("Orange Money"), note: "Vente de beignets", occurred_on: day.(9))
    demo.operations.create!(kind: "expense", amount: 50_000, category: cat.("Logement"), wallet: wallet.("Orange Money"), note: "Loyer", occurred_on: day.(2))
    demo.operations.create!(kind: "expense", amount: 25_000 + m * 3_000, category: cat.("Alimentation"), wallet: wallet.("Espèces"), note: "Courses alimentaires", occurred_on: day.(3))
    demo.operations.create!(kind: "expense", amount: 12_000, category: cat.("Alimentation"), wallet: wallet.("Espèces"), note: "Marché Mfoundi", occurred_on: day.(12))
    demo.operations.create!(kind: "expense", amount: 10_000 + m * 1_000, category: cat.("Transport"), wallet: wallet.("Espèces"), note: "Taxi / moto", occurred_on: day.(5))
    demo.operations.create!(kind: "expense", amount: 5_000, category: cat.("Communication"), wallet: wallet.("MTN MoMo"), note: "Forfait internet", occurred_on: day.(6))
    demo.operations.create!(kind: "expense", amount: 8_000, category: cat.("Loisirs"), wallet: wallet.("Espèces"), note: "Sortie", occurred_on: day.(14))
  end

  demo.budgets.create!(category: cat.("Alimentation"), limit_amount: 60_000)
  demo.budgets.create!(category: cat.("Transport"), limit_amount: 15_000)
  demo.budgets.create!(category: cat.("Loisirs"), limit_amount: 20_000)
  demo.budgets.each { |b| b.check_alerts!(today) }
  demo.savings_goals.create!(name: "Rentrée scolaire", target_amount: 100_000, saved_amount: 35_000, target_date: Date.new(today.year + (today.month > 6 ? 1 : 0), 6, 30))
  demo.recurring_operations.create!(kind: "expense", amount: 50_000, category: cat.("Logement"), wallet: wallet.("Orange Money"),
                                    note: "Loyer", frequency: "monthly", next_on: (today >> 1).beginning_of_month + 1)
end

puts "OK — admin@monbudget.cm / Admin2026 · demo@monbudget.cm / Demo2026"
