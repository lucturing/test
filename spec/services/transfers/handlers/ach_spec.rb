require 'rails_helper'

RSpec.describe Transfers::Handlers::Ach do
  let_it_be(:account) do
    create(
      :account,
      tp_id: '321cba',
      bank_client: 'fbo',
      last_available_balance: 1_000_00
    )
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.second }

  let_it_be(:cp, reload: true) do
    create(
      :counterparty,
      creator: user,
      account: account,
      name: 'My Counterparty'
    )
  end

  let_it_be(:xfer, reload: true) do
    Transfer.create(
      from: account,
      to: cp,
      service: 'standard',
      amount_in_cents: 10_000,
      process_on: 2.hours.from_now.iso8601,
      creator: user,
      idempotency_key: '123',
      account: account
    )
  end

  before do
    allow_any_instance_of(HiddenTemple::Ach).to receive(
      :online?
    ).and_return false
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#new' do
    it 'expects a transfer to be provided' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    it 'doesnt raise any errors if there are none' do
      expect { subject.validate_transfer }.to_not raise_error
    end

    it 'raises an error if the transfer has already been processed' do
      xfer.update(processed_at: Time.now.utc)
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        'Transfer has already been processed'
      )
    end

    it 'raises an error if the "from" is nil' do
      xfer.from = nil
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Field 'from' cannot be nil"
      )
    end

    it 'raises an error if the "from" is a goal' do
      xfer.from = create(:goal, account: account, creator: user)
      xfer.to = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Invalid 'from' type"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises an error if the "from" is a bill_reserve' do
      xfer.from = create(:bill_reserve, account: account, creator: user)
      xfer.to = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Invalid 'from' type"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises an error if the "to" is nil' do
      xfer.to = nil
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Field 'to' cannot be nil"
      )
    end

    it 'raises an error if the "to" is a goal' do
      xfer.to = create(:goal, account: account, creator: user)
      xfer.from = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Invalid 'from' type"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises an error if the "to" is a bill_reserve' do
      xfer.to = create(:bill_reserve, account: account, creator: user)
      xfer.from = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Invalid 'from' type"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'does not raise an error if the "from" is a counterparty and the account balance is < xfer amount' do
      xfer.from = cp
      xfer.to = account.tap { |a| a.update(last_available_balance: 0) }

      expect { subject.validate_transfer }.to_not raise_error
    end

    it 'raises an error if the "to" is a counterparty and the account has insufficient funds' do
      xfer.to = cp
      xfer.from = account.tap { |a| a.update(last_available_balance: 0) }
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Cannot send ACH Transfer #{xfer.id}; account does not have sufficient funds"
      )
      expect(xfer.reload.error_message).to eq 'insufficient funds'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end
  end

  describe '#validate_high_risk_counterparty' do
    before do
      cp.update(
        risk_score: Counterparty::HIGH_RISK_SCORE,
        plaid_institution_id: 'abc_123'
      )
      xfer.update(from: cp, to: account)
    end

    it 'cancels the transfer if the counterparty is the from and high risk and microdeposits' do
      xfer.from.update(plaid_institution_id: nil)

      expect { subject.validate_high_risk_counterparty }.to raise_error(
        Transfers::ProcessingError,
        Transfer::PLAID_VERIF_UNKNOWN_FAILED
      )
      expect(
        xfer.reload.error_message
      ).to eq 'Linked account is not fully supported by the Plaid network. To transfer into Zeta log in to the other institution to create the transfer.'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    context 'based on amount' do
      it 'cancels the transfer and raises an error if it exceeds the amount limitation' do
        xfer.update(amount_in_cents: 501_00)
        expect { subject.validate_high_risk_counterparty }.to raise_error(
          Transfers::ProcessingError,
          'limit_exceeded'
        )
        expect(
          xfer.reload.error_message
        ).to eq 'This transfer will exceed your limit.'
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end

      it 'does not cancel the transfer if its within the amount limitation' do
        expect { subject.validate_high_risk_counterparty }.to_not raise_error
      end
    end

    context 'based on frequency limitation' do
      let_it_be(:in_safety_range) do
        Transfer.create(
          from: cp,
          to: account,
          service: 'standard',
          amount_in_cents: 50_000,
          process_on: 8.days.ago,
          processed_at: 8.days.ago,
          status: 'sent',
          creator: user,
          idempotency_key: '1234',
          account: account
        )
      end

      it 'does not cancel the transfer if there are none in range' do
        in_safety_range.update(
          process_on: 30.days.ago,
          completion_estimate: 30.days.ago,
          processed_at: 30.days.ago
        )
        expect { subject.validate_high_risk_counterparty }.to_not raise_error
      end

      it 'raises an error and cancels the transfer if there is one in range' do
        expect { subject.validate_high_risk_counterparty }.to raise_error(
          Transfers::ProcessingError,
          'high_risk_too_frequent'
        )
        expect(
          xfer.reload.error_message
        ).to eq 'Sorry, your linked My Counterparty account cannot be used to transfer funds at this time. Please contact your concierge for more information.'
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end
    end
  end

  describe '#amount_in_dollars' do
    it 'returns the expected string amount in dollars for 10_000' do
      expect(subject.amount_in_dollars).to eq '100.00'
    end

    it 'returns the expected string amount in dollars for 12345' do
      xfer.amount_in_cents = 12_345
      expect(subject.amount_in_dollars).to eq '123.45'
    end
  end

  describe '#create_params' do
    it 'returns the expected hash for a debit of the account transfer' do
      expect(subject.create_params).to eq(
        {
          account_id: '321cba',
          amount: '100.00',
          counterparty_id:
            cp.external_keys.find_by(client: account.bank_client).token,
          direction: 'credit',
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: 'standard',
          # Used in non-production environments to simulate real ACH transfers
          userdata: {
            manual: true,
            scheduled_settlement: 0
          }
        }
      )
    end

    it 'returns the expected hash for a credit to the account transfer' do
      xfer.update(from: cp, to: account)
      expect(subject.create_params).to eq(
        {
          account_id: '321cba',
          amount: '100.00',
          counterparty_id:
            cp.external_keys.find_by(client: account.bank_client).token,
          direction: 'debit',
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: 'standard',
          # Used in non-production environments to simulate real ACH transfers
          userdata: {
            manual: true,
            scheduled_settlement: 0
          }
        }
      )
    end
  end

  describe '#process' do
    let(:good_mock_response) do
      Vault::Responses::Generic.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    end

    before do
      allow_any_instance_of(Vault::Client).to receive_message_chain(
        :ach_api,
        :create
      ).and_return good_mock_response
    end

    it 'ensures the transfer is validated first' do
      expect(subject).to receive(:validate_transfer)
      subject.process
    end

    it 'puts the transfer into a submitting state' do
      expect(subject).to receive(:handle_response).and_return true
      subject.process
      expect(xfer.reload.status).to eq 'submitting'
    end

    it 'returns the transfer object' do
      r = subject.process
      expect(r.id).to eq xfer.id
    end

    it 'makes a call to Hidden Temple to register the ACH if HT is online' do
      ht = HiddenTemple::Ach.new(transfer: xfer)
      expect(ht).to receive(:online?).and_return true
      expect(ht).to receive(:create)
      expect(HiddenTemple::Ach).to receive(:new).with(
        transfer: xfer
      ).and_return ht
      subject.process
    end

    it 'raises if a balance check is needed and the check fails' do
      xfer.from = cp
      xfer.to = account
      xfer.require_balance_check = true
      checker =
        Transfers::BalanceChecker.new(transfer: xfer, use_cached_balance: true)
      expect(checker).to receive(:should_cancel?).and_return true
      expect(Transfers::BalanceChecker).to receive(:new).with(
        transfer: xfer
      ).and_return checker
      msg = 'My Counterparty has insufficient funds to transfer into Zeta'
      expect { subject.process }.to raise_error(Transfers::ProcessingError, msg)
      expect(xfer.reload.error_message).to eq msg
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end
  end

  describe '#handle_response' do
    let(:good_mock_response) do
      Vault::Responses::Generic.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    end

    let(:bad_mock_response) do
      Vault::Responses::Generic.new(
        OpenStruct.new(status: 500, body: {}.to_json)
      )
    end

    let(:timeout_response) do
      Vault::Responses::Generic.new(
        OpenStruct.new(status: nil, body: {}.to_json)
      )
    end

    let(:matching_from_and_to_response) do
      Vault::Responses::Generic.new(
        OpenStruct.new(
          status: 400,
          body: {
            error: 'Originating account identical to counterparty.'
          }.to_json
        )
      )
    end

    it 'expects the response as an argument' do
      expect { subject.handle_response }.to raise_error ArgumentError
    end

    it 'raises an error if the response is not good' do
      expect { subject.handle_response(bad_mock_response) }.to raise_error(
        Transfers::ProcessingError,
        'ACH could not be submitted - {:status=>500, :data=>#<OpenStruct>}'
      )
    end

    it 'canceles and raises an error if the response a dupe from and to' do
      expect {
        subject.handle_response(matching_from_and_to_response)
      }.to raise_error(Transfers::ProcessingError, 'ACH could not be submitted')
      expect(
        xfer.reload.error_message
      ).to eq "Transfers can't be from and to the same account"
    end

    it 'raises a retry error if the response times out' do
      expect { subject.handle_response(timeout_response) }.to raise_error(
        Transfers::WillRetryProcessingError,
        'enqueue for retry'
      )
    end

    it 'updates the transfer status and id if its successful' do
      expect(xfer.status).to_not eq 'pending'
      expect(xfer.tp_id).to eq nil
      expect(xfer.processed_at).to eq nil
      subject.handle_response(good_mock_response)
      expect(xfer.reload.status).to eq 'pending'
      expect(xfer.tp_id).to eq 'good_treasury_id'
      expect(xfer.processed_at).to_not eq nil
    end

    it 'generates an activity for a funding transfer thats successful' do
      xfer.update(
        is_account_funding_transfer: true,
        from: xfer.to,
        to: xfer.from
      )
      expect { subject.handle_response(good_mock_response) }.to change(
        ActivityEvent,
        :count
      ).by(1)
    end
  end

  describe '#dd_pt_2_notify_if_needed' do
    let_it_be(:xfer) do
      create(
        :transfer,
        account: account,
        from: cp,
        recurring_transfer_id: nil,
        status: 'sent'
      )
    end

    let_it_be(:xfer2) do
      create(
        :transfer,
        account: account,
        from: cp,
        recurring_transfer_id: nil,
        status: 'sent'
      )
    end

    let_it_be(:xfer3) do
      create(
        :transfer,
        account: account,
        from: cp,
        recurring_transfer_id: nil,
        status: 'sent'
      )
    end

    let_it_be(:xfer4) do
      create(
        :transfer,
        account: account,
        from: cp,
        recurring_transfer_id: nil,
        status: 'sent'
      )
    end

    it 'sends an email to account owners after 4 consecutive non-recurring xfers and no dir dep' do
      account.update(first_direct_deposit_at: nil, account_type: 'joint')

      mail_obj =
        Mailchimp::Journeys.new(
          user: user,
          journey_name: 'direct_deposit_reminder_journey_pt2'
        )

      partner_mail_obj =
        Mailchimp::Journeys.new(
          user: partner,
          journey_name: 'direct_deposit_reminder_journey_pt2'
        )

      expect(mail_obj).to receive(:process).and_call_original
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'direct_deposit_reminder_journey_pt2'
      ).and_return mail_obj

      expect(partner_mail_obj).to receive(:process).and_call_original
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: partner,
        journey_name: 'direct_deposit_reminder_journey_pt2'
      ).and_return partner_mail_obj

      subject.dd_pt_2_notify_if_needed
    end

    it 'wont send any emails if the notification meta is already set' do
      account.notification_meta['direct_deposit_reminder_journey_pt2'] =
        Time.current
      account.save

      expect(Mailchimp::Journeys).to_not receive(:new)
      subject.dd_pt_2_notify_if_needed
    end

    it 'doesnt notify if the account had a dirdep' do
      account.update(first_direct_deposit_at: Time.current)
      expect(Mailchimp::Journeys).to_not receive(:new)
      subject.dd_pt_2_notify_if_needed
    end
  end

  describe '#dd_pt_3_notify_if_needed' do
    let_it_be(:recurring_xfer) do
      create(:recurring_transfer, creator: user, to: account, from: cp)
    end

    let_it_be(:xfer) do
      create(
        :transfer,
        status: 'sent',
        account: account,
        to: account,
        from: cp,
        recurring_transfer_id: recurring_xfer.id
      )
    end
    let_it_be(:xfer2) do
      create(
        :transfer,
        status: 'sent',
        account: account,
        to: account,
        from: cp,
        recurring_transfer_id: recurring_xfer.id
      )
    end

    it 'sends an email to account owners after 2 consecutive recurring xfers and no dir dep' do
      account.update(first_direct_deposit_at: nil, account_type: 'joint')

      mail_obj =
        Mailchimp::Journeys.new(
          user: user,
          journey_name: 'direct_deposit_reminder_journey_pt3'
        )

      partner_mail_obj =
        Mailchimp::Journeys.new(
          user: partner,
          journey_name: 'direct_deposit_reminder_journey_pt3'
        )

      expect(mail_obj).to receive(:process).and_call_original
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'direct_deposit_reminder_journey_pt3'
      ).and_return mail_obj

      expect(partner_mail_obj).to receive(:process).and_call_original
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: partner,
        journey_name: 'direct_deposit_reminder_journey_pt3'
      ).and_return partner_mail_obj

      subject.dd_pt_3_notify_if_needed
    end

    it 'wont send any emails if the notification meta is already set' do
      account.notification_meta['direct_deposit_reminder_journey_pt3'] =
        Time.current
      account.save

      expect(Mailchimp::Journeys).to_not receive(:new)
      subject.dd_pt_3_notify_if_needed
    end

    it 'doesnt notify if the account had a dirdep' do
      account.update(first_direct_deposit_at: Time.current)
      expect(Mailchimp::Journeys).to_not receive(:new)
      subject.dd_pt_3_notify_if_needed
    end
  end
end
