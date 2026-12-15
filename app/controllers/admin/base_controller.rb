module Admin
  # EF14 : l'administrateur gère les comptes et les catégories par défaut.
  # Il n'a PAS accès au détail des opérations des utilisateurs.
  class BaseController < ApplicationController
    before_action :require_admin
    layout "admin"
  end
end
