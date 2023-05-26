module Transactions
  module Processors
    class Transfer
      attr_reader :tx, :category, :transfer
      delegate :root_adjustment, :is_interest?, to: :transfer
      delegate :description, to: :namer

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.team.new_or_existing_category(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            )
        @transfer = tx.transfer
      end

      def process
        unless transfer && transfer.provider != ::Transfer::ZETA_BOOK_KEY &&
                 category
          return false
        end

        Fraud::SubmitTransferJob.perform_later(transfer_id: transfer.id)
        was_interest = tx.interest

        tx.update(
          category: usable_category,
          original_category: tx.category.name,
          name: tx.name_editor_id.present? ? tx.name : name,
          name_is_stable: true,
          original_name: tx.name,
          description: description,
          original_description: tx.description,
          recurring_transfer_frequency: namer.recurring_transfer_frequency,
          interest: is_interest?,
          zeta_ownership:
            is_interest? || transfer.recurring_transfer_id.present? ||
              transfer.source&.is_a?(BillPayment) ||
              transfer.source&.is_a?(PaydayInstance) || false,
          referred_referral_log: matched_referred_log,
          referrer_referral_log: matched_referrer_log
        )
      end

      def usable_category
        return tx.category if tx.category_editor_id
        if transfer.check?
          tx.account.team.new_or_existing_category(name: 'other expense') ||
            category
        elsif is_interest?
          tx.account.team.new_or_existing_category(name: 'interest') || category
        elsif transfer.root_adjustment&.code == Fee::PREMIUM_TAXES_FEE
          tx.account.team.new_or_existing_category(name: 'taxes') || category
        else
          category
        end
      end

      def is_interest?
        name.in?(
          [
            Namers::Transfers::InternalAdjustment::INTEREST_TX_NAME,
            Namers::Transfers::InternalAdjustment::VIP_TX_NAME
          ]
        )
      end

      def name
        @name ||= namer.name
      end

      def namer
        @namer ||= Namers::Transfer.new(source: transfer, tx: tx)
      end

      def matched_referred_log
        unless root_adjustment&.code == Referrals::Payout::REFERRED_CODE
          return nil
        end

        log = root_adjustment.source
        return log if transfer.account_id == log&.referred_account_id
      end

      def matched_referrer_log
        unless root_adjustment&.code == Referrals::Payout::REFERRER_CODE
          return nil
        end

        log = root_adjustment.source
        referral_owner_id = log&.referral_link&.owner_id
        log if transfer.account.user_ids.include?(referral_owner_id)
      end
    end
  end
end
