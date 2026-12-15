class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "MonBudget <no-reply@monbudget.local>")
  layout "mailer"
end
