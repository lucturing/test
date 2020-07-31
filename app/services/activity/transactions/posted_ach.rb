module Activity
  module Transactions
    class PostedAch < Activity::Base
      include ApplicationHelper

      EVENT = 'posted_ach'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def from_name
        if transaction.transfer.from_type == 'Goal'
          transaction.transfer.from.nickname
        elsif transaction.transfer.from_type == 'Counterparty'
          transaction.transfer.from.plaid_institution_name
        elsif transaction.transfer.from_type == 'Account'
          'your Zeta Account'
        end
      end

      def to_name
        if transaction.transfer.to_type == 'Goal'
          transaction.transfer.to.nickname
        elsif transaction.transfer.to_type == 'Counterparty'
          transaction.transfer.to.plaid_institution_name
        elsif transaction.transfer.to_type == 'Account'
          'your Zeta Account'
        end
      end

      def body
        if transaction.debit?
          "Transfer to #{to_name} is complete."
        else
          "A transfer from #{from_name} was deposited to the account."
        end
      end

      def title
        transaction.debit? ? 'Your transfer is complete' : 'Money in the bank'
      end

      def process
        return false unless transaction.transfer

        if user.push_new_charges
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta: meta.merge(grouping: 'transaction')
          ).create
        end
      end

      def process_async
        process
      end

      def title
        str =
          if meta['owner'] == 'me'
            'Your '
          else
            "#{user.partner.first_name.possessive} "
          end
        str += 'Zeta Card made a purchase for '
        str += "$#{cents_to_dollars(transaction.amount_in_cents)} "
        str + "at #{transaction.name}"
      end
    end
  end
end
