module Transfers
  class MetaDeriver
    ONE_INS_ID = 'ins_129417'
    attr_reader :account, :from_type, :from_id, :user, :requested_service

    def initialize(
      account:,
      from_type:,
      from_id:,
      user:,
      requested_service: Transfer::DEFAULT_SERVICE
    )
      @from_type = from_type
      @from_id = from_id
      @user = user
      @requested_service = requested_service
      @account = account
    end

    def derived_service
      return Transfer::DEFAULT_SERVICE if force_standard?
      if from_counterparty && account.is_vip?
        Transfer::SAMEDAY_SERVICE
      elsif first_incoming_ach?
        Transfer::SAMEDAY_SERVICE
      else
        requested_service
      end
    end

    def require_balance_check
      return false if account.ach_trusted_at?
      return false unless from_type == 'Counterparty'

      Transfer
        .where(
          creator_id: user.me_and_partners.map(&:id),
          from_type: 'Counterparty',
          service: derived_service
        )
        .where(status: 'sent')
        .empty?
    end

    private

    def first_incoming_ach?
      from_type == 'Counterparty' &&
        Transfer.where(
          creator_id: user.me_and_partners.map(&:id),
          from_type: 'Counterparty'
        ).empty?
    end

    def force_standard?
      from_counterparty&.ach? &&
        from_counterparty&.plaid_institution_id == ONE_INS_ID
    end

    def from_counterparty
      return unless from_type == 'Counterparty'

      @from_counterparty ||= Counterparty.find_by(id: from_id)
    end
  end
end
