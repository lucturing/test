module Bills
  class Creator
    include ::SchedulingValidations

    attr_reader :data, :user, :errors

    def initialize(data:, user:)
      @data = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @errors = []
    end

    def bill
      @bill ||=
        begin
          attrs = data.to_h
          attrs[:starts_on] =
            attrs[:starts_on] ? Date.parse(attrs[:starts_on]) : Date.current

          # @TODO - remove this once 4.0.3 is the dominant version
          attrs[:deprecated_bill_counterparty_id] = attrs[:bill_counterparty_id]
          Bill
            .new(
              attrs.except(
                :split_data,
                :original_trans_id,
                :bill_counterparty_id
              )
            )
            .tap do |b|
              if (attrs[:original_trans_id])
                tx =
                  Tran.find_by(
                    id: attrs[:original_trans_id],
                    account: user.accounts
                  )
                b.source = tx if tx
              end

              if attrs[:split_data] && attrs[:split_data].length > 0
                b.split_data = JSON.parse(attrs[:split_data])
              end
              b.split_data = {} unless b.split_data.present?
              b.frequency = b.frequency&.downcase
            end
        end
    end
    alias obj bill

    def create
      backfill_smart_feature if bill.smart_reserve?
      validate_schedule
      validate_amount
      return bill if errors.present?

      # @TODO - remove this once 4.0.3 is the dominant version
      unless bill.bill_counterparty
        bill.bill_counterparty =
          BillCounterparty.new(
            account: bill.account,
            name: bill.name,
            creator: user
          )
      end

      bill.save if bill.valid?

      if !bill.persisted?
        bill
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      if bill.source
        first_payment = bill.reload.bill_payments.order(:due_date).first
        if first_payment && bill.source.bill_payment_id.nil?
          bill.source.update(bill_payment_id: first_payment.id)
        end
      end

      bill
    end

    def validate_amount
      if bill.amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: 'Must be present' }
      elsif bill.amount_in_cents < 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a positive integer'
        }
      end
    end

    def backfill_smart_feature
      return unless bill.smart_reserve?
      feature = UserFeature.find_by(name: UserFeature::SMART_BILLS)
      bill.account.users.map { |user| feature&.enable_for(user: user) }
    end
  end
end
