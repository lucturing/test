module Transactions
  class Processor
    TRANSFER_NAME = 'Zeta EXT-XFER'
    MOBILE_DEPOSIT = 'Mobile Deposit - ID:'
    attr_reader :transactions, :account, :activity_events

    def initialize(transactions:, account:)
      @transactions = ::Tran.where(id: transactions.map(&:id))
      @account = account
      @activity_events = []
    end

    def process
      handle_enriched_categories_and_name
      update_account_timestamps
      handle_notifications
      transactions.where(processed_data_at: nil).update_all(
        processed_data_at: Time.now.utc
      )
    end

    def handle_enriched_categories_and_name
      categories = account.users.first.categories
      transfer_cat = categories.find_by(name: 'transfer')
      other_income_cat = categories.find_by(name: 'other income')
      transactions.select do |t|
        t.transfer_id.present? && t.category_editor_id.nil? ||
          t.name == TRANSFER_NAME
      end.map do |t|
        t.update(category: transfer_cat, original_category: transfer_cat.name)
      end

      transactions.select do |t|
        t.check_deposit_id.present? && t.category_editor_id.nil? ||
          t.name.include?(MOBILE_DEPOSIT)
      end.map do |t|
        t.update(
          category: other_income_cat, original_category: other_income_cat.name
        )
      end

      enrichment =
        Bureau.new.enrich(trans: transactions.select(&:eligible_for_enrichment))
      if enrichment.status == 200
        enrichment.data.map do |t_data|
          if t_data && t_data.id
            to_update =
              transactions.select do |trans|
                trans.id.to_i == t_data.id.to_i
              end.first
            if to_update
              new_category =
                categories.select do |cat|
                  cat.name.downcase == t_data.category.downcase
                end.first || to_update.category

              to_update.update(
                name:
                  if to_update.name_editor_id.present?
                    to_update.name
                  else
                    t_data.vendor_name ||
                      t_data.clean_name.split(' ').map(&:capitalize).join(' ')
                  end,
                category: new_category,
                original_category: new_category&.name,
                vendor_matcher_id: t_data.vendor_matcher_id
              )
            end
          end
        end
      end
    end

    def update_account_timestamps
      return unless transactions.present?

      account.update(
        last_transaction_posted_at:
          transactions.order(occurred_at: :desc).first.occurred_at
      )

      if account.first_transaction_at.nil? && transactions.count > 0
        account.mark_first_transaction(
          transaction: transactions.order(:occurred_at).first
        )
      end

      if account.initially_funded_at.nil? && transactions.credit.count > 0
        account.update(initially_funded_at: Time.now.utc)
        account.issue_cards unless account.cards_issued?
        account.users.map do |user|
          AnalyticsEvent.create(
            pfm_identity: user.reportable_identity,
            name: 'account-activated',
            data: {
              amount:
                '%.2f' % (transactions.credit.sum(:amount_in_cents).to_f / 100)
            },
            source: 'ruby',
            target: 'mixpanel'
          )
        end
      end

      if account.first_debited_at.nil? && transactions.debit.count > 0
        account.update(first_debited_at: Time.now.utc)
      end
    end

    def handle_notifications
      account.users.map do |user|
        if user.push_new_charges
          transactions.where(processed_notifications_at: nil).not_hold
            .map do |t|
            @activity_events <<
              ActivityEvent.create(
                event: Activity::Transactions::NewTransaction::EVENT,
                user: user,
                meta: { id: t.id, async: true }
              )
          end
        end
      end
      transactions.where(processed_notifications_at: nil).update_all(
        processed_notifications_at: Time.now.utc
      )
    end
  end
end
