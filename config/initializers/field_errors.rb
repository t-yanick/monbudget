# Les erreurs sont affichées par nos propres styles (.has-error / .field-error) :
# on désactive l'enveloppe <div class="field_with_errors"> de Rails.
ActionView::Base.field_error_proc = proc { |html_tag, _instance| html_tag }
