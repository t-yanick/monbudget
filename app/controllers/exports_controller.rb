require "csv"

# EF17 : export de l'historique (CSV, ou PDF via l'impression du navigateur)
class ExportsController < ApplicationController
  def new
    @from = Date.current.beginning_of_month
    @to = Date.current
  end

  def csv
    load_operations
    data = CSV.generate(col_sep: ";") do |csv|
      csv << ["Date", "Type", "Catégorie", "Description", "Moyen de paiement", "Montant (FCFA)"]
      @operations.each do |op|
        csv << [op.occurred_on.strftime("%d/%m/%Y"), op.kind_label, op.category&.name, op.note, op.wallet&.name, op.signed_amount]
      end
      csv << []
      csv << ["", "", "", "Total revenus", "", @income]
      csv << ["", "", "", "Total dépenses", "", -@expense]
      csv << ["", "", "", "Solde de la période", "", @income - @expense]
    end
    # BOM UTF-8 pour qu'Excel affiche bien les accents
    send_data "﻿#{data}", filename: "monbudget_#{@from}_#{@to}.csv", type: "text/csv; charset=utf-8"
  end

  def printable
    load_operations
    render layout: "print"
  end

  private

  def load_operations
    @from = parse_date(params[:from]) || Date.current.beginning_of_month
    @to = parse_date(params[:to]) || Date.current
    @from, @to = @to, @from if @from > @to
    @operations = current_user.operations.includes(:category, :wallet)
                              .where(occurred_on: @from..@to).order(:occurred_on, :created_at)
    @income = @operations.select(&:income?).sum(&:amount)
    @expense = @operations.select(&:expense?).sum(&:amount)
  end
end
