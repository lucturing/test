module Transactions
  class Enricher
    TRANSFER_CAT_NAME = 'transfer'
    FEE_CAT_NAME = 'fees'
    OTHER_INCOME_CAT_NAME = 'other income'
    TRANSFER_NAME = 'ext-xfer'
    TRANSFER_NAME_2 = 'extxfer'
    MOBILE_DEPOSIT = 'mobile deposit'
    RETURNED_TRANSFER_MATCHER = 'ach return r'
    DIR_DEP_REFERRAL_THRESHOLD = 200_00

    attr_reader :transactions, :account

    def initialize(transactions:, account:)
      @transactions = transactions
      @account = account
    end

    def team
      @team ||= account.team
    end

    def transfer_category
      @transfer_category ||=
        team.new_or_existing_category(name: TRANSFER_CAT_NAME)
    end

    def fee_category
      @fee_category ||= team.new_or_existing_category(name: FEE_CAT_NAME)
    end

    def other_income_category
      @other_income_category ||=
        team.new_or_existing_category(name: OTHER_INCOME_CAT_NAME)
    end

    def process
      handle_local_modifications
      enrich_from_bureau
      flag_direct_deposits
      sync_incoming_aches
      assign_card_events
      apply_rules
      process_payday_rules
      check_bill_vendors
    end

    def apply_rules
      rules = account.rules.active.order(:updated_at)
      transactions.map do |tx|
        next if tx.chargeback_type.present?
        next if tx.transfer_id.present?

        if tx.card.present?
          card_rules = rules.for_card(tx.card)
          if card_rules.present?
            card_rules.map do |rule|
              Rules::Applier.new(tx:, rule:).process
            end

            # find any non-card rules that wouldve applied
            non_card_applicable_rules =
              rules
              .not_card
              .category
              .select { |r| Rules::Matcher.new(tx:, rule: r).matches? }
            if non_card_applicable_rules.present? &&
               !tx.processed_notifications_at.present?
              ActivityEvent.create(
                user: tx.card.user,
                event: Activity::Transactions::ConflictingCardRule::EVENT,
                meta: {
                  async: true,
                  id: tx.id
                }
              )
            end
            next # dont process other rules if card rule exists.
          end
        end
        rules.not_card.map do |rule|
          if Rules::Matcher.new(tx:, rule:).matches?
            Rules::Applier.new(tx:, rule:).process
          end
        end
      end
    end

    def flag_direct_deposits
      matchers = transactions.select { |tx| tx.direct_deposit }
      return unless matchers.present?

      unless account.first_direct_deposit_at
        account.update(first_direct_deposit_at: Time.current)
      end

      matchers.map do |dirdep|
        unless !account.qualified_for_referral_full_conversion_at? && (dirdep.amount_in_cents >= DIR_DEP_REFERRAL_THRESHOLD)
          next
        end

        dirdep.account.update(
          qualified_for_referral_full_conversion_at: Time.current
        )
      end

      # map in case theres more than one account in the set
      matchers
        .map(&:account)
        .uniq
        .map { |a| Tiers::Vip.new(account: a).enable_if_qualifies }
    end

    def sync_incoming_aches
      # Ensure that we have the most up-to-date data for incoming ACHs once
      # their transactions show up in the system
      account.incoming_ach_data.pending.where(effective_date: 1.day.ago..Time.current).each do |iad|
        ::IncomingAches::SyncJob.perform_later(id: iad.id)
      end
    end

    def process_payday_rules
      transactions
        .select(&:credit?)
        .map do |deposit|
          next if AutomationInstance.exists?(tran_id: deposit.id)
          next if deposit&.transfer&.scheduled_settlement&.after?(Time.current)

          AutomationInstances::ProcessingQualifier
            .new(tx: deposit.reload)
            .matching_instances
            .map do |payday|
              deposit.update(related_automation_instance_id: payday.id)
              payday.process(tx: deposit) # async by default
            end
        end
    end

    def transfer_detected?(tx)
      tx.transfer_id.present? && tx.category_editor_id.nil? ||
        (tx.original_name || tx.name).downcase.include?(TRANSFER_NAME) ||
        (tx.original_name || tx.name).downcase.include?(TRANSFER_NAME_2)
    end

    def zeta_fee_detected?(tx)
      return false if tx.transfer.blank?

      xfer = tx.transfer
      xfer.from_internal_adjustment? && xfer.source.code.in?(Fee::FEES.keys + Fee::CREDIT_CODES.keys)
    end

    def check_deposit_detected?(tx)
      tx.check_deposit_id.present?
    end

    def returned_transfer_detected?(tx)
      (tx.original_name || tx.name).downcase.include?(
        RETURNED_TRANSFER_MATCHER
      ) && tx.transfer_id.nil?
    end

    def handle_local_modifications
      transactions.map do |tx|
        create_note_from_memo(tx)

        if returned_transfer_detected?(tx)
          Processors::ReturnedTransferClawback.new(tx:).process
        elsif zeta_fee_detected?(tx)
          Processors::Transfer.new(tx:, category: fee_category).process
        elsif transfer_detected?(tx)
          Processors::Transfer.new(tx:, category: transfer_category).process
        elsif check_deposit_detected?(tx)
          Processors::CheckDeposit.new(tx:, category: other_income_category)
                                  .process
        end
      end
    end

    def create_note_from_memo(tx)
      if tx&.check_deposit&.memo.present?
        tx.notes.find_or_create_by(
          body: tx.check_deposit.memo,
          creator: tx.check_deposit.creator
        )
      elsif tx&.bill_payment&.memo.present?
        tx.notes.find_or_create_by(
          body: tx.bill_payment.memo,
          creator: tx.bill_payment.bill&.creator
        )
      elsif tx&.transfer&.notes.present?
        tx.notes.find_or_create_by(
          body: tx.transfer.notes,
          creator: tx.transfer.creator
        )
      end
    end

    def enrich_from_bureau
      enrichment =
        Bureau.new.enrich(data: transactions.select(&:eligible_for_enrichment))
      return unless enrichment.status == 200

      enrichment.data.map do |t_data|
        next unless t_data && t_data.id

        to_update =
          transactions.select { |trans| trans.id.to_i == t_data.id.to_i }.first
        next unless to_update

        new_category =
          if Category::DEFAULT_CATEGORY_NAMES.include?(t_data.category.downcase)
            # If category is one of our system defaults, find or create it
            team.new_or_existing_category(name: t_data.category.downcase)
          else
            # If category is NOT one of our system defaults, just use what's already there
            to_update.category
          end

        processed_name =
          t_data.vendor_name ||
          t_data.clean_name.split(' ').map(&:capitalize).join(' ')

        to_update.update(
          name:
            to_update.name_editor_id.present? ? to_update.name : processed_name,
          processed_name:,
          category: new_category,
          original_category: new_category&.name,
          vendor_matcher_id: t_data.vendor_matcher_id,
          bureau_vendor_id: t_data.vendor_id,
          direct_deposit: t_data.dd_payroll
        )
      end
    end

    def assign_card_events
      transactions.map do |tx|
        next if tx.external_trace_id.blank?

        CardEvents::AssignToTransaction.new(tx:).process
      end
    end

    def check_bill_vendors
      eligible_trans = transactions.select do |tx|
        tx.spend_from_editor_id.nil? && tx.subaccount_id.nil? && tx.bill_payment_id.nil? && tx.bureau_vendor_id.present?
      end
      eligible_trans.map do |tx|
        matching_bills = tx.account.bills.active.where(bureau_vendor_id: tx.bureau_vendor_id)
        next unless matching_bills.present?

        matching_payment = matching_bills.map do |b|
          Transactions::BillAssignment.new(
            transaction: tx,
            bill: b
          ).matching_payment
        end.min_by(&:due_date)
        next unless matching_payment

        editor = Transactions::Editor.new(
          tx:,
          params: { bill_payment_id: matching_payment.id },
          allow_partial_tagging: true
        )
        editor.process
        next unless tx.reload.bill_payment.present?

        Rules::Creator.new(
          tx:,
          rule_type: 'spend_from_bill',
          user: tx.card&.user || account.owners.first
        ).create
      end
    end
  end
end
