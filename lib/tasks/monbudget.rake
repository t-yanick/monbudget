namespace :monbudget do
  desc "Génère les opérations récurrentes arrivées à échéance pour tous les utilisateurs (à lancer chaque jour par cron)"
  task recurring: :environment do
    total = 0
    User.where(blocked: false).find_each do |user|
      total += RecurringOperation.generate_due_for(user).size
    end
    puts "#{total} opération(s) récurrente(s) créée(s)."
  end
end
