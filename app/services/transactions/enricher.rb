module Transactions
  class Enricher
    TRANSFER_CAT_NAME = 'transfer'
    OTHER_INCOME_CAT_NAME = 'other income'
    TRANSFER_NAME = 'ext-xfer'
    TRANSFER_NAME_2 = 'extxfer'
    MOBILE_DEPOSIT = 'Mobile Deposit - ID:'
    RETURNED_TRANSFER_MATCHER = 'ach return r'

    attr_reader :transactions, :account

    def initialize(transactions:, account:)
      @transactions = transactions
      @account = account
    end

    def categories
      @categories ||= account.users.first.categories
    end

    def transfer_category
      @transfer_category ||= categories.find_by(name: TRANSFER_CAT_NAME)
    end

    def other_income_category
      @other_income_category ||= categories.find_by(name: OTHER_INCOME_CAT_NAME)
    end

    def process
      handle_local_modifications
      enrich_from_bureau
    end

    def handle_local_modifications
      transactions.map do |t|
        if t.name.downcase.include?(RETURNED_TRANSFER_MATCHER) &&
             t.transfer_id.nil?
          Processors::ReturnedTransferClawback.new(tx: t).process
          next
        end

        if t.transfer_id.present? && t.category_editor_id.nil? ||
             t.name.include?(TRANSFER_NAME) || t.name.include?(TRANSFER_NAME_2)
          Processors::Transfer.new(tx: t, category: transfer_category).process
        elsif t.check_deposit_id.present? && t.category_editor_id.nil? ||
              t.name.include?(MOBILE_DEPOSIT)
          Processors::CheckDeposit.new(tx: t, category: other_income_cateogry)
        end
      end
    end

    def update_check_deposit
      t.update(
        category: other_income_cat, original_category: other_income_cat.name
      )
    end

    def enrich_from_bureau
      enrichment =
        Bureau.new.enrich(trans: transactions.select(&:eligible_for_enrichment))
      return unless enrichment.status == 200

      enrichment.data.map do |t_data|
        next unless t_data && t_data.id
        to_update =
          transactions.select { |trans| trans.id.to_i == t_data.id.to_i }.first
        next unless to_update

        new_category =
          categories.select do |cat|
            cat.name.downcase == t_data.category.downcase
          end.first || to_update.category

        new_name =
          if to_update.name_editor_id.present?
            to_update.name
          else
            t_data.vendor_name ||
              t_data.clean_name.split(' ').map(&:capitalize).join(' ')
          end

        to_update.update(
          name: new_name,
          category: new_category,
          original_category: new_category&.name,
          vendor_matcher_id: t_data.vendor_matcher_id
        )
      end
    end
  end
end
