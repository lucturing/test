module Treasury
  class Apply < Base
    RESOURCE = '/apply/account_application'

    REJECTED_STATUS = 'rejected'
    APPROVED_STATUS = 'approved'
    EQUIFAX_DECLINE = 'Equifax Related Decline'
    OTHER_DECLINE = 'ID Not Validated Decline'
    MANUAL_REVIEW = 'manual_review'
    DELAYED_STATUS = 'delayed'

    def retrieve(id:)
      client.get(resource: RESOURCE + "/#{id}")
    end

    def create(params:, idempotency_key:)
      client.post(
        resource: RESOURCE, idempotency_key: idempotency_key, data: params
      )
    end
  end
end
