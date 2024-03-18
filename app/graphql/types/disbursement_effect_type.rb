module Types
  class DisbursementEffectType < BaseObject
    field :id, ID, null: true
    def id
      @object.respond_to?(:id) ? @object.id : SecureRandom.hex
    end

    field :name, String, null: true
    def name
      to =
        if @object.respond_to?(:target)
          @object.target
        else
          @object['to_type'].constantize.find_by(id: @object['to_id'])
        end

      if @object.is_a?(::AutomationDisbursement)
        return @object.name(user: current_user)
      end

      case to
      when ::Account
        if @object.transfer_context == PaySomeone::Query::ZETA_PAY_CONTEXT &&
             to.zeta_pay_eligible? &&
             @object.zeta_payee&.zeta_tags&.active.present?
          "$#{@object.zeta_payee.zeta_tags.active.name}"
        elsif to.users.include?(current_user)
          "#{to.owner_first_names.possessive} Zeta account"
        else
          "an external account (***#{to.mask})"
        end
      when ::Counterparty
        to.name
      when ::Subaccount, ::Goal, ::BillReserve
        to.nickname
      else
        ''
      end
    end

    field :amount_in_cents, Integer, null: true
    def amount_in_cents
      if @object.respond_to?(:expected_or_processed_amount_in_cents)
        @object.expected_or_processed_amount_in_cents
      elsif @object.respond_to?(:amount_in_cents)
        @object.amount_in_cents
      else
        @object['amount_in_cents']
      end
    end

    field :lunchlady_amount_in_cents, Integer, null: true
    def expected_amount_in_cents
      unless @object.is_a?(::AutomationDisbursement) &&
               @object.source.is_a?(::AutomationRule) &&
               @object.source.next_instance
        return @object.amount_in_cents || @object['amount_in_cents']
      end

      @object.lunchlady_estimated_amount_in_cents(
        for_instance: @object.source.next_instance
      )
    end

    field :priority, Integer, null: true
    def priority
      @object.respond_to?(:priority) ? @object.priority : @object['priority']
    end

    field :to, Types::Union::TransferrableSource, null: true
    def to
      if @object.respond_to?(:target)
        @object.target
      else
        @object['to_type'].constantize.find_by(id: @object['to_id'])
      end
    end

    field :to_id, ID, null: true
    def to_id
      @object.respond_to?(:target_id) ? @object.target_id : @object['to_id']
    end

    field :to_type, String, null: true
    def to_type
      if @object.respond_to?(:target_type)
        @object.target_type
      else
        @object['to_type']
      end
    end

    field :transfer_id, ID, null: true
    def transfer_id
      @object['transfer_id']
    end

    field :transfer, Types::TransferType, null: true
    def transfer
      if @object['transfer_id'].present?
        ::Transfer.find_by(id: @object['transfer_id'])
      end
    end

    field :error_message, String, null: true
    def error_message
      @object['error_message']
    end

    field :transfer_context, Types::Enum::TransferContext, null: true
    def transfer_context
      @object['transfer_context']
    end

    field :zeta_payee_id, ID, null: true
    def zeta_payee_id
      @object['zeta_payee_id']
    end

    field :realized_amount_in_cents, Integer, null: true
    def realized_amount_in_cents
      @object['realized_amount_in_cents']
    end

    field :fulfillment_status, String, null: true
    def fulfillment_status
      @object['fulfillment_status']
    end
  end
end
