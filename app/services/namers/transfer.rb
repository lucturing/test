module Namers
  class Transfer < Base
    include ApplicationHelper

    delegate :to,
             :from,
             :amount_in_cents,
             :status,
             :creator,
             :internal_book?,
             :external_book?,
             :root_adjustment,
             :from_type,
             :to_type,
             :from_account,
             :to_account,
             :check?,
             :disbursements,
             :account_direction,
             :provider,
             to: :source
    delegate :credit?, to: :tx, allow_nil: true

    def name
      if source.root_adjustment&.is_a?(InternalAdjustment)
        return(
          Namers::Transfers::InternalAdjustment.new(transfer: source, tx: tx)
            .name
        )
      end

      namer =
        case provider
        when ::Transfer::ACH_KEY
          Namers::Transfers::Ach
        when ::Transfer::BOOK_KEY
          Namers::Transfers::Book
        when ::Transfer::CHECK_ISSUE_KEY
          Namers::Transfers::CheckIssue
        when ::Transfer::WIRE_KEY
          Namers::Transfers::Wire
        when ::Transfer::ZETA_ACH_KEY
          Namers::Transfers::ZetaAch
        when ::Transfer::ZETA_BOOK_KEY
          Namers::Transfers::InternalBook
        end

      namer ? namer.new(transfer: source, tx: tx).name : fallback_name
    end

    def predictive_name
      if source.root_adjustment&.is_a?(InternalAdjustment)
        return(
          Namers::Transfers::InternalAdjustment.new(transfer: source, tx: tx)
            .predictive_name
        )
      end

      namer =
        case provider
        when ::Transfer::ACH_KEY
          Namers::Transfers::Ach
        when ::Transfer::BOOK_KEY
          Namers::Transfers::Book
        when ::Transfer::CHECK_ISSUE_KEY
          Namers::Transfers::CheckIssue
        when ::Transfer::WIRE_KEY
          Namers::Transfers::Wire
        when ::Transfer::ZETA_ACH_KEY
          Namers::Transfers::ZetaAch
        when ::Transfer::ZETA_BOOK_KEY
          Namers::Transfers::InternalBook
        end

      if namer
        namer.new(transfer: source, tx: tx).predictive_name
      else
        fallback_name
      end
    end

    def description
      return "Due #{source.due_date}" if source.is_a?(BillPayment)
      return '' if root_adjustment

      creator_name = creator.first_name.possessive
      frequency =
        source.recurring_transfer ? " #{recurring_transfer_frequency}" : ''
      xfer_type = check? ? 'check' : 'transfer'
      source_or_destination =
        if external_book? && has_owner_overlap?
          if credit?
            "from #{from_account.owner_first_names.possessive} Zeta account"
          else
            "to #{to_account.owner_first_names.possessive} Zeta account"
          end
        elsif external_book?
          if credit?
            "from an external account (***#{from_account&.mask})"
          else
            "to an external account (***#{to_account&.mask})"
          end
        else
          "from #{from_name} to #{to_name}"
        end

      "#{creator_name}#{frequency} #{xfer_type} #{source_or_destination}"
    end

    def recurring_transfer_frequency
      return unless source.recurring_transfer
      source.frequency.humanize.downcase
    end

    def from_name
      if from.is_a?(Counterparty)
        from.plaid_institution_name || from.name
      else
        from.nickname
      end
    end

    def to_name
      if to.is_a?(Counterparty)
        to.plaid_institution_name || to.name
      else
        return 'Zeta' if disbursements.count > 1
        return to.nickname unless disbursements.present? && disbursements.one?

        disb = disbursements.first

        if disb.effects.one? && disb.effects.first['to_type'] == 'Goal'
          goal = Goal.find_by(id: disb.effects.first['to_id'])
          return goal ? goal.nickname : to.nickname
        else
          return 'Zeta'
        end
        to.nickname
      end
    end

    private

    def fallback_name
      "moved #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
    end

    def has_owner_overlap?
      return false unless to_account.present? && from_account.present?

      (to_account.user_ids & from_account.user_ids).length > 0
    end
  end
end
