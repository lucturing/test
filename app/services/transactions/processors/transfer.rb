module Transactions
  module Processors
    class Transfer
      attr_reader :tx, :category, :transfer

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.users.first&.categories&.find_by(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            )
        @transfer = tx.transfer
      end

      def process
        unless transfer && transfer.provider != ::Transfer::ZETA_BOOK_KEY &&
                 category
          return false
        end

        Fraud::SubmitTransferTransactionJob.perform_later(transaction_id: tx.id)

        tx.update(
          category: usable_category,
          original_category: tx.category.name,
          name: tx.name_editor_id.present? ? tx.name : name,
          original_name: tx.name,
          description: description,
          original_description: tx.description,
          recurring_transfer_frequency: recurring_transfer_frequency,
          interest: is_interest?,
          referred_referral_log: matched_referred_log,
          referrer_referral_log: matched_referrer_log
        )
      end

      def is_interest?
        name == ::InternalAdjustment::INTEREST_TX_NAME
      end

      def is_check_issue?
        transfer.check?
      end

      def usable_category
        return tx.category if tx.category_editor_id
        if is_check_issue?
          tx.account.users.first.categories.find_by(name: 'other expense') ||
            category
        elsif is_interest?
          tx.account.users.first.categories.find_by(name: 'other income') ||
            category
        else
          category
        end
      end

      def name
        if root_adjustment.present?
          root_adjustment.derived_transaction_name
        else
          transfer.derived_transaction_name(credit: tx.credit?)
        end
      end

      def description
        return '' if root_adjustment

        str =
          if transfer.creator.first_name.last == 's'
            "#{transfer.creator.first_name}'"
          else
            "#{transfer.creator.first_name}'s"
          end

        str += " #{recurring_transfer_frequency}" if transfer.recurring_transfer

        str +=
          " #{transfer.check? ? 'check' : 'transfer'} from #{from_name} to #{to_name}"
        str
      end

      def from_name
        if transfer.from_type == 'Counterparty'
          transfer.from.plaid_institution_name || transfer.from.name
        else
          transfer.from.nickname
        end
      end

      def to_name
        if transfer.to_type == 'Counterparty'
          cp = transfer.to
          cp.plaid_institution_name || cp.name
        else
          return 'Zeta' if transfer.disbursements.count > 1
          unless transfer.disbursements.present? && transfer.disbursements.one?
            return transfer.to.nickname
          end

          disb = transfer.disbursements.first

          if disb.effects.one? && disb.effects.first['to_type'] == 'Goal'
            goal = Goal.find_by(id: disb.effects.first['to_id'])
            return goal ? goal.nickname : transfer.to.nickname
          else
            return 'Zeta'
          end
          transfer.to.nickname
        end
      end

      def recurring_transfer_frequency
        if transfer.recurring_transfer.present?
          transfer.frequency.humanize.downcase
        end
      end

      def matched_referred_log
        unless root_adjustment&.code == Referrals::Payout::REFERRED_CODE
          return nil
        end

        log = transfer.root_adjustment.source
        return log if transfer.account_id == log&.referred_account_id
      end

      def matched_referrer_log
        unless root_adjustment&.code == Referrals::Payout::REFERRER_CODE
          return nil
        end

        log = transfer.root_adjustment.source
        referral_owner_id = log&.referral_link&.owner_id
        log if transfer.account.user_ids.include?(referral_owner_id)
      end

      def root_adjustment
        @root_adjustment ||= transfer.root_adjustment
      end
    end
  end
end
