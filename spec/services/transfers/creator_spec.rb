require 'rails_helper'

RSpec.describe Transfers::Creator do
  let_it_be(:account_balance) { 1000_00 }
  let_it_be(:account) do
    create(:account, :with_limits, last_current_balance: account_balance)
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }
  let_it_be(:to) { create(:goal, account: account, creator: user) }
  let_it_be(:counterparty) do
    create(:counterparty, creator: user, risk_score: 'low')
  end
  let(:data) do
    {
      from_id: account.id,
      from_type: account.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      service: 'standard',
      amount_in_cents: 10_000,
      process_on: Date.today.iso8601,
      notes: 'This is for my conscience'
    }
  end
  let(:bill_reserve_balance) { 100_00 }
  let(:subject) { described_class.new(user: user, data: data) }

  before do
    Limits::Upserter.new(limited_object: account).process
    allow(Accounts::BalancePresenter).to receive(:new)
      .with(account: account)
      .and_return(
        OpenStruct.new(
          checking_balance: account_balance + bill_reserve_balance,
          available_checking_balance: account_balance,
          balance: account_balance + bill_reserve_balance
        )
      )
  end

  describe '#new' do
    it 'expects arguments for user and data' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: data) }.to_not raise_error
    end

    it 'creates an empty array for errors' do
      expect(subject.errors).to eq []
    end

    it 'instantiates a new transfer object with expected attributes' do
      t = subject.transfer
      expect(t).to be_a Transfer
      expect(t.process_on).to eq Date.parse(data[:process_on])
      expect(t.from).to eq account
      expect(t.to).to eq to
      expect(t.amount_in_cents).to eq 10_000
      expect(t.service).to eq 'standard'
      expect(t.creator).to eq user
      expect(t.status).to eq 'hold'
      expect(t.notes).to eq 'This is for my conscience'
      expect(t.memo).to eq nil
    end

    context 'with a check counterparty' do
      let_it_be(:counterparty) { create(:counterparty, :check, creator: user) }
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: counterparty.id,
          to_type: counterparty.class.to_s,
          service: 'standard',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          notes: 'This is for my conscience'
        }
      end

      it 'defaults the memo field on a transfer for a check' do
        t = subject.transfer
        expect(
          subject.transfer.memo
        ).to eq "#{user.first_name} #{user.last_name}"
      end

      it 'uses the memo if one is passed' do
        data[:memo] = 'my memo'
        expect(subject.transfer.memo).to eq 'my memo'
      end

      context 'when process_now is true & account balance is insufficient' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: counterparty.id,
            to_type: counterparty.class.to_s,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Date.today.iso8601,
            process_now: true,
            notes: 'This is for my conscience'
          }
        end
        let_it_be(:account_balance) { 0 }

        it 'does not create the transfer' do
          expect { subject.create }.to_not(change { Transfer.count })
          expect(subject.transfer).to_not be_persisted
        end

        it 'populates validation errors' do
          subject.create
          expect(subject.errors).to eq [
               {
                 error:
                   'Available to Spend balance is $0.00, and not enough for this transfer and its fee.',
                 field: 'amount_in_cents'
               }
             ]
        end
      end
      context 'when process_now is true & account balance would not cover the fee + check amount' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: counterparty.id,
            to_type: counterparty.class.to_s,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Date.today.iso8601,
            process_now: true,
            notes: 'This is for my conscience'
          }
        end
        let_it_be(:account_balance) { 10_000 }

        it 'does not create the transfer' do
          expect { subject.create }.to_not(change { Transfer.count })
          expect(subject.transfer).to_not be_persisted
        end

        it 'populates validation errors' do
          subject.create
          expect(subject.errors).to eq [
               {
                 error:
                   'Available to Spend balance is $100.00, and not enough for this transfer and its fee.',
                 field: 'amount_in_cents'
               }
             ]
        end
      end
    end

    it 'records an error if the process_on datetime isnt valid' do
      data[:process_on] = nil
      expect { subject }.to_not raise_error
      expect(subject.errors).to eq [
           { field: 'process_on', error: 'must be on a valid date' }
         ]
    end

    context 'an instant book' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          service: 'standard',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          process_now: nil,
          notes: 'This is for my conscience'
        }
      end

      it 'parses the process on and keeps it if theres not been a batch today' do
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end

      it 'moves the process on if todays batch is already run' do
        BatchTracker.create!(
          batch_type: 'standard_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end
    end

    context 'an ach' do
      let(:data) do
        {
          from_id: counterparty.id,
          from_type: counterparty.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          service: 'sameday',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          notes: 'This is for my conscience'
        }
      end

      it 'parses the process on and keeps it if theres not been a batch today' do
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end

      it 'moves the process on if todays batch is already run' do
        BatchTracker.create!(
          batch_type: 'sameday_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(
             data[:process_on]
           ) + 1.day
      end

      it 'doesnt move the process on if a different batch has already run today' do
        BatchTracker.create!(
          batch_type: 'standard_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end
    end

    context 'a check' do
      let_it_be(:counterparty) { create(:counterparty, :check, creator: user) }
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: counterparty.id,
          to_type: counterparty.class.to_s,
          service: 'standard',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          notes: 'This is for my conscience',
          process_now: false
        }
      end

      it 'parses the process on and keeps it if theres not been a batch today' do
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end

      it 'moves the process on if todays batch is already run' do
        BatchTracker.create!(
          batch_type: 'sameday_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(
             data[:process_on]
           ) + 1.day
      end

      it 'doesnt move the process on if batch is already run & process_now is true' do
        BatchTracker.create!(
          batch_type: 'standard_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end

      it 'doesnt move the process on if a different batch has already run today' do
        BatchTracker.create!(
          batch_type: 'standard_transfers',
          schedule_date: Date.today
        )
        expect(subject.transfer.process_on).to eq Date.parse(data[:process_on])
      end
    end
  end

  describe '#format_date' do
    it 'returns a datetime object from the provided string at the right hour for processing' do
      Timecop.freeze(Time.parse('2020-07-08')) do
        expect(subject.format_date(Time.now.utc.iso8601)).to eq Date.parse(
             '2020-07-08'
           )
      end
    end

    it 'rescues the error but records it if its an invalid date' do
      subject.format_date(nil)
      expect(subject.errors).to eq [
           { field: 'process_on', error: 'must be on a valid date' }
         ]
    end
  end

  describe '#validate_amount' do
    context 'external transfer' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_type: counterparty.class.to_s,
          to_id: counterparty.id,
          service: 'standard',
          amount_in_cents: 1_000_001,
          process_on: Transfers::Processor.next_standard_time.to_date
        }
      end

      it 'appends errors if the amount is over the limit' do
        subject.validate_amount
        expect(subject.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 "This transfer will exceed your limit on #{Transfers::Processor.next_standard_time.strftime('%B %-d')}. Either edit the amount or move it to another day."
             }
           ]
      end
    end

    context 'internal book transfer' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          service: 'standard',
          amount_in_cents: 1_000_001,
          process_on: Transfers::Processor.next_standard_time.iso8601
        }
      end

      it 'doesnt append errors if the amount is over the limit' do
        subject.validate_amount
        expect(subject.errors).to eq []
      end
    end
  end

  describe '#validate_conflicts' do
    let(:data) do
      {
        from_id: account.id,
        from_type: account.class.to_s,
        to_type: counterparty.class.to_s,
        to_id: counterparty.id,
        service: 'standard',
        amount_in_cents: 10_000,
        process_on: Transfers::Processor.next_standard_time.iso8601
      }
    end
    it 'appends errors to the errors collection if there are conflicts' do
      checker = Accounts::TransferConflictChecker.new(obj: Transfer.new(data))
      conflict_time = 1.day.from_now
      msg =
        "Because of your upcoming transfer on #{
          conflict_time.strftime('%B %-d')
        } it exceeds your daily transfer limit of $10,000.00. Either edit the amount or move it to another day."
      expect(checker).to receive(:conflicts).at_least(2).times.and_return [
                    { conflict_time => msg }
                  ]
      expect(Accounts::TransferConflictChecker).to receive(
        :new
      ).and_return checker
      subject.validate_conflicts
      expect(subject.errors).to eq [{ field: 'amount_in_cents', error: msg }]
    end

    it 'doesnt append errors if there are no conflicts' do
      subject.validate_conflicts
      expect(subject.errors).to eq []
    end
  end

  describe '#validate_from' do
    let(:data) do
      {
        from_id: from.id,
        from_type: from.class.to_s,
        to_id: to.id,
        to_type: to.class.to_s,
        service: 'standard',
        amount_in_cents: 10_000,
        process_on: Date.today.iso8601,
        notes: 'This is for my conscience'
      }
    end

    context 'the from account is found and is the creators' do
      let(:from) { account }
      it 'doesnt append errors' do
        subject.validate_from
        expect(subject.errors).to eq []
      end
    end

    context 'if the from account is not found' do
      let(:from) { double(id: Account.maximum(:id) + 10, class: 'Account') }
      it 'appends errors' do
        subject.validate_from
        expect(subject.errors).to eq [
             { field: 'from_id', error: 'could not be found' }
           ]
      end
    end

    context 'if the from account is not the creators' do
      let(:from) { create(:account, owners: [user.partners.first]) }
      it 'appends errors' do
        subject.validate_from
        expect(subject.errors).to eq [
             { field: 'from_id', error: 'could not be found' }
           ]
      end
    end

    context 'if the from account is a counterparty' do
      let(:from) { counterparty }

      it 'doesnt append errors' do
        subject.validate_from
        expect(subject.errors).to eq []
      end

      context 'and the context is paysomeone' do
        let(:from) { create :counterparty, context: :paysomeone }

        it 'appends errors' do
          subject.validate_from
          expect(subject.errors).to eq [
               { field: 'from_id', error: 'could not be found' },
               {
                 error: "Sorry, you can't pull funds from that account",
                 field: 'from_type'
               }
             ]
        end
      end
    end
  end

  describe '#validate_to' do
    let(:data) do
      {
        from_id: account.id,
        from_type: account.class.to_s,
        to_id: to.id,
        to_type: to.class.to_s,
        service: 'standard',
        amount_in_cents: 10_000,
        process_on: Date.today.iso8601,
        notes: 'This is for my conscience'
      }
    end

    context 'the to account is found and is the creators' do
      let(:to) { create(:account, owners: [user]) }

      it 'doesnt append errors' do
        subject.validate_to
        expect(subject.errors).to eq []
      end
    end

    context 'if the from account is not found' do
      let(:to) { double(id: Account.maximum(:id) + 10, class: 'Account') }

      it 'appends errors' do
        subject.validate_to
        expect(subject.errors).to eq [
             { field: 'to_id', error: 'could not be found' }
           ]
      end
    end

    context 'if the from account is not the creators' do
      let(:to) { create(:account, owners: [user.partners.first]) }
      it 'does not append errors' do
        subject.validate_to
        expect(subject.errors).to eq []
      end
    end

    context 'if the from account is not the creators or their partners' do
      let(:to) { create(:account) }
      it 'appends errors' do
        subject.validate_to
        expect(subject.errors).to eq [
             { field: 'to_id', error: 'could not be found' }
           ]
      end
    end
  end

  describe '#validate_recipient' do
    context 'context is zeta_pay and zeta_payee_id is a valid user ID' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          context: 'zeta_pay',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          notes: 'This is for my conscience',
          zeta_payee_id: partner.id
        }
      end

      it 'doesnt append errors' do
        subject.validate_recipient
        expect(subject.errors).to eq []
      end
    end

    context 'context is zeta_pay and zeta_payee_id is blank' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          context: 'zeta_pay',
          amount_in_cents: 10_000,
          process_on: Date.today.iso8601,
          notes: 'This is for my conscience'
        }
      end

      it 'appends errors' do
        subject.validate_recipient
        expect(subject.errors).to eq [
             {
               field: 'zeta_payee_id',
               error:
                 'Must specify a recipient when sending a Zeta Pay transfer.'
             }
           ]
      end
    end
  end

  describe '#create' do
    it 'validates the necessary things' do
      expect(subject).to receive(:validate_from)
      expect(subject).to receive(:validate_to)
      expect(subject).to receive(:validate_process_on)
      expect(subject).to receive(:validate_amount)
      expect(subject).to receive(:validate_counterparty_risk_limitations)
      subject.create
    end

    context 'internal book transfer' do
      it 'persists the transfer if there are no errors' do
        subject.create
        expect(subject.transfer.persisted?).to eq true
      end

      it 'appends model errors to the errors object' do
        subject.transfer.creator = nil
        subject.create
        expect(subject.errors).to eq [
             { field: 'creator_id', error: "can't be blank" },
             { field: 'creator_type', error: "can't be blank" }
           ]
      end

      context 'when ATS is insufficient but ATS + Bill Reserve is sufficient' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: to.id,
            to_type: 'Goal',
            service: 'standard',
            amount_in_cents: 1005_00,
            process_on: Date.today.iso8601,
            process_now: true,
            notes: 'This is for my conscience',
            include_full_available_account_balance:
              include_full_available_account_balance
          }
        end

        context 'include_full_available_account_balance is false' do
          let(:include_full_available_account_balance) { false }

          it 'does not create the transfer' do
            expect { subject.create }.to_not(change { Transfer.count })
            expect(subject.transfer).to_not be_persisted
          end

          it 'populates validation errors' do
            subject.create
            expect(subject.errors).to eq [
                 {
                   error:
                     'Available to Spend balance is $1,000.00, and not enough for this transfer.',
                   field: 'amount_in_cents'
                 }
               ]
          end
        end

        context 'include_full_available_account_balance is true' do
          let(:include_full_available_account_balance) { true }

          it 'creates the transfer' do
            expect { subject.create }.to(change { Transfer.count }.by(1))
            expect(subject.transfer).to be_persisted
          end
        end
      end

      context 'with disbursements' do
        let(:data) do
          {
            from_id: counterparty.id,
            from_type: counterparty.class.to_s,
            to_id: account.id,
            to_type: account.class.to_s,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Transfers::Processor.next_standard_time.iso8601,
            disbursements: [
              { amount_in_cents: 5000, to_id: to.id, to_type: to.class.to_s }
            ]
          }
        end

        it 'creates any expected disbursements' do
          expect { subject.create }.to change(Disbursement, :count).by(1)
          obj = subject.obj
          expect(obj.disbursements.count).to eq 1
          expect(obj.disbursements.last.effects.length).to eq 1
          expect(
            obj.disbursements.last.effects.first['amount_in_cents']
          ).to eq 5000
          expect(obj.disbursements.last.effects.first['to_id']).to eq to.id
          expect(obj.disbursements.last.effects.first['to_type']).to eq to.class
               .to_s
        end
      end

      context 'check issue transfers with process now set' do
        let(:to) { create(:counterparty, :check, creator: user) }

        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: to.id,
            to_type: to.class.to_s,
            service: 'sameday',
            amount_in_cents: 300,
            process_on: Transfers::Processor.next_standard_time.iso8601,
            process_now: true
          }
        end

        it 'processes the transfer' do
          pr = Transfers::Processor.new(transfer: Transfer.new)
          expect(pr).to receive(:process)
          expect(Transfers::Processor).to receive(:new).and_return pr
          res = subject.create
          puts subject.errors
          expect(res.persisted?).to eq true
        end

        context 'with insufficient funds for the transfer' do
          let_it_be(:account_balance) { 250 }

          it 'does not create the transfer' do
            expect { subject.create }.to_not change { Transfer.count }
            expect(subject.errors).to eq [
                 {
                   error:
                     'Available to Spend balance is $2.50, and not enough for this transfer and its fee.',
                   field: 'amount_in_cents'
                 }
               ]
          end
        end
      end

      context 'book transfers with process now set' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: to.id,
            to_type: to.class.to_s,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Transfers::Processor.next_standard_time.iso8601,
            process_now: true
          }
        end

        it 'processes the transfer' do
          pr = Transfers::Processor.new(transfer: Transfer.new)
          expect(pr).to receive(:process)
          expect(Transfers::Processor).to receive(:new).and_return pr
          expect(subject.create.persisted?).to eq true
        end

        context 'with insufficient funds for the transfer' do
          let_it_be(:account_balance) { 250 }

          it 'does not create the transfer' do
            expect { subject.create }.to_not change { Transfer.count }
            expect(subject.errors).to eq [
                 {
                   error:
                     'Available to Spend balance is $2.50, and not enough for this transfer.',
                   field: 'amount_in_cents'
                 }
               ]
          end
        end
      end

      context 'book transfers without process now set' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: to.id,
            to_type: to.class.to_s,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Transfers::Processor.next_standard_time.iso8601,
            process_now: false
          }
        end

        it 'processes the transfer' do
          expect(Transfers::Processor).to_not receive(:new)
          expect(subject.create.persisted?).to eq true
        end

        context 'with currently insufficient funds for the transfer' do
          let_it_be(:account_balance) { 250 }

          it 'creates the transfer' do
            expect { subject.create }.to change { Transfer.count }.by(1)
            expect(subject.errors).to eq []
          end

          it 'processes the transfer' do
            expect(Transfers::Processor).to_not receive(:new)
            expect(subject.create.persisted?).to eq true
          end
        end
      end
    end

    context 'ach_credit transfer with high risk counterparty' do
      let_it_be(:counterparty) do
        create(:counterparty, creator: user, risk_score: 'high')
      end
    end

    context 'external transfers' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_type: counterparty.class.to_s,
          to_id: counterparty.id,
          service: 'standard',
          amount_in_cents: 10_000,
          process_on: Transfers::Processor.next_standard_time.iso8601
        }
      end

      it 'validates the necessary things' do
        expect(subject).to receive(:validate_from)
        expect(subject).to receive(:validate_to)
        expect(subject).to receive(:validate_process_on)
        expect(subject).to receive(:validate_amount)
        expect(subject).to receive(:validate_conflicts)
        expect(subject).to receive(:validate_counterparty_risk_limitations)
        subject.create
      end

      it 'persists the transfer if there are no errors' do
        subject.create
        expect(subject.transfer.persisted?).to eq true
      end

      it 'appends model errors to the errors object' do
        subject.transfer.creator = nil
        subject.create
        expect(subject.errors).to eq [
             { field: 'creator_id', error: "can't be blank" },
             { field: 'creator_type', error: "can't be blank" }
           ]
      end

      context 'external transfers with process now set' do
        let(:data) do
          {
            from_id: account.id,
            from_type: account.class.to_s,
            to_type: counterparty.class.to_s,
            to_id: counterparty.id,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Transfers::Processor.next_standard_time.iso8601,
            process_now: true
          }
        end

        it 'doesnt immediately process the transfer' do
          expect(Transfers::Processor).to_not receive(:new)
          expect(subject.create.persisted?).to eq true
        end
      end

      context 'from a counterparty to an account' do
        let(:amount_in_cents) { 800_00 }
        let(:data) do
          {
            from_id: counterparty.id,
            from_type: counterparty.class.to_s,
            to_type: account.class.to_s,
            to_id: account.id,
            service: 'standard',
            amount_in_cents: amount_in_cents,
            process_on: Transfers::Processor.next_standard_time.to_date.iso8601
          }
        end

        context 'high risk counterparty pulling money in to zeta' do
          let_it_be(:counterparty) do
            create(
              :counterparty,
              creator: user,
              risk_score: 'high',
              nickname: "Dave's",
              plaid_institution_id: 'ins_1'
            )
          end

          context 'when the amount is over the limit' do
            let(:amount_in_cents) { 600_00 }

            it 'returns an error if the amount is over the high risk limitation' do
              expect { subject.create }.to_not change(Transfer, :count)
              expect(subject.errors).to eq [
                   {
                     field: 'amount_in_cents',
                     error:
                       "This transfer will exceed your limit on #{Transfers::Processor.next_standard_time.strftime('%B %-d')}. Please contact your Concierge for more information."
                   }
                 ]
            end

            context 'when its from a Piermont account' do
              it 'returns an error' do
                counterparty.update(
                  cached_routing_number:
                    TransferrableValidations::PIERMONT_ROUTING_NUMBER
                )
                expect { subject.create }.to_not change(Transfer, :count)
                expect(subject.errors).to eq [
                     {
                       field: 'amount_in_cents',
                       error:
                         'Incoming transfers from this linked account are not supported. To transfer into Zeta, log in to the other institution to create the transfer.'
                     }
                   ]
              end
            end

            context 'when its from a microdeposit counterparty' do
              it 'returns an error' do
                counterparty.update(plaid_institution_id: nil)
                expect { subject.create }.to_not change(Transfer, :count)
                expect(subject.errors).to eq [
                     {
                       field: 'amount_in_cents',
                       error:
                         'Linked account is not fully supported by the Plaid network. To transfer into Zeta, log in to the other institution to create the transfer.'
                     }
                   ]
              end
            end

            context 'when theres another transfer scheduled too closely' do
              let(:amount_in_cents) { 50_00 }
              let_it_be(:existing) do
                create(
                  :transfer,
                  from: counterparty,
                  to: account,
                  amount_in_cents: 500_00,
                  process_on: Date.today,
                  creator: counterparty.creator
                )
              end

              it 'returns an error if there is another transfer in date range' do
                expect { subject.create }.to_not change(Transfer, :count)
                expected_future_date =
                  BankingDaysFrom.new(
                    from: existing.completion_estimate,
                    days_to_add: 12
                  ).calculate
                expect(subject.errors).to eq [
                     {
                       field: 'amount_in_cents',
                       error:
                         "Sorry, your linked Dave's account cannot be used for another transfer until #{expected_future_date.strftime('%B %-d')}. Please contact your Concierge for more information."
                     }
                   ]
              end

              it 'does not error if there is another transfer but its out of range' do
                expected_future_date =
                  BankingDaysFrom.new(
                    from: existing.completion_estimate,
                    days_to_add: 14
                  ).calculate
                data[:process_on] = expected_future_date

                expect { subject.create }.to change(Transfer, :count)
                expect(subject.errors).to eq []
              end
            end
          end
        end

        it 'submits transfer information to fraud integration' do
          allow(Fraud::AssessTransferRiskJob).to receive(:perform_later)
          subject.create
          expect(Fraud::AssessTransferRiskJob).to have_received(:perform_later)
            .with(transfer_id: subject.obj.id)
        end
      end

      context 'from a counterparty to a goal' do
        let(:data) do
          {
            from_id: counterparty.id,
            from_type: counterparty.class.to_s,
            to_type: to.class.to_s,
            to_id: to.id,
            service: 'standard',
            amount_in_cents: 10_000,
            process_on: Transfers::Processor.next_standard_time.iso8601
          }
        end
      end
    end
  end

  describe 'Cross-team, cross account transfers where creator is on both accounts' do
    let_it_be(:team_a) { create(:team) }
    let_it_be(:team_b) { create(:team) }
    let_it_be(:account) { create(:account, :with_limits, tp_id: 'abc123') }
    let_it_be(:account2) { create(:account, :with_limits, tp_id: '321cba') }
    let_it_be(:user) { account.users.first }

    let(:params) do
      {
        from_id: account.id,
        from_type: 'Account',
        to_id: account2.id,
        to_type: 'Account',
        service: 'standard',
        amount_in_cents: 1_00,
        process_on: Date.tomorrow
      }
    end

    let(:subject) { described_class.new(user: user, data: params) }

    before do
      account2.account_ownerships.destroy_all
      account.users.map { |u| account2.account_ownerships.create(user: u) }
    end

    it 'creates the transfer with expected props' do
      expect { subject.create }.to_not raise_error
      expect(subject.errors).to eq []
      expect(subject.obj.persisted?).to eq true
      expect(subject.obj.provider).to eq 'book'
    end

    context 'from account to crossteam subaccount' do
      let_it_be(:goal) { create(:goal, account: account2) }

      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: goal.id,
          to_type: 'Goal',
          service: 'standard',
          amount_in_cents: 1_00,
          process_on: Date.tomorrow
        }
      end

      it 'creates the transfer with expected props' do
        expect { subject.create }.to_not raise_error
        expect(subject.errors).to eq []
        expect(subject.obj.persisted?).to eq true
        expect(subject.obj.provider).to eq 'book'
        expect(subject.obj.account).to eq account
      end
    end

    context 'from subaccount to crossteam subaccount' do
      let_it_be(:goal) { create(:goal, account: account) }
      let_it_be(:goal2) { create(:goal, account: account2) }

      let(:params) do
        {
          from_id: goal.id,
          from_type: 'Goal',
          to_id: goal2.id,
          to_type: 'Goal',
          service: 'standard',
          amount_in_cents: 1_00,
          process_on: Date.tomorrow
        }
      end

      it 'creates the transfer with expected props' do
        expect { subject.create }.to_not raise_error
        expect(subject.errors).to eq []
        expect(subject.obj.persisted?).to eq true
        expect(subject.obj.provider).to eq 'book'
        expect(subject.obj.account).to eq account
      end
    end
  end

  describe 'Cross-team, cross account transfers from joint to one of the partners personal accounts' do
    let_it_be(:account2) do
      create(:account, :with_limits, tp_id: '321cba', owners: [partner])
    end
    let(:params) do
      {
        from_id: account.id,
        from_type: 'Account',
        to_id: account2.id,
        to_type: 'Account',
        service: 'sameday',
        amount_in_cents: 1_00,
        process_on: Date.current
      }
    end

    let(:subject) { described_class.new(user: user, data: params) }

    it 'creates the transfer with expected props' do
      expect { subject.create }.to_not raise_error
      expect(subject.errors).to eq []
      expect(subject.obj.persisted?).to eq true
      expect(subject.obj.provider).to eq 'book'
    end
  end

  describe 'Cross-team, cross account transfers from partners personal account to joint account' do
    let_it_be(:account2) do
      create(:account, :with_limits, tp_id: '321cba', owners: [partner])
    end
    let(:params) do
      {
        from_id: account2.id,
        from_type: 'Account',
        to_id: account.id,
        to_type: 'Account',
        service: 'sameday',
        amount_in_cents: 1_00,
        process_on: Date.current
      }
    end

    let(:subject) { described_class.new(user: user, data: params) }

    it 'raises errors and doesnt create the transfer' do
      expect { subject.create }.to_not raise_error
      expect(subject.errors).to eq [
           { error: 'could not be found', field: 'from_id' }
         ]
      expect(subject.obj.persisted?).to eq false
    end
  end

  describe 'Cross-team, cross account transfers where creator is on one of two accounts' do
    let_it_be(:team_a) { create(:team) }
    let_it_be(:team_b) { create(:team) }
    let_it_be(:account) { create(:account, :with_limits, tp_id: 'abc123') }
    let_it_be(:account2) { create(:account, :with_limits, tp_id: '321cba') }

    let(:user) { account.users.first }

    let(:params) do
      {
        from_id: account.id,
        from_type: 'Account',
        to_id: account2.id,
        to_type: 'Account',
        service: 'standard',
        amount_in_cents: 1_00,
        process_on: Date.tomorrow
      }
    end

    let(:subject) { described_class.new(user: user, data: params) }

    it 'raises errors and doesnt create the transfer' do
      expect { subject.create }.to_not raise_error
      expect(subject.errors).to eq [
           { error: 'could not be found', field: 'to_id' }
         ]
      expect(subject.obj.persisted?).to eq false
    end

    context 'from account to crossteam subaccount' do
      let_it_be(:goal) { create(:goal, account: account2) }

      let(:params) do
        {
          from_id: account.id,
          from_type: 'Account',
          to_id: goal.id,
          to_type: 'Goal',
          service: 'standard',
          amount_in_cents: 1_00,
          process_on: Date.tomorrow
        }
      end

      it 'doesnt create the transfer with expected props' do
        expect { subject.create }.to_not raise_error
        expect(subject.errors).to eq [
             { error: 'could not be found', field: 'to_id' }
           ]
        expect(subject.obj.persisted?).to eq false
        expect(subject.obj.provider).to eq 'book'
      end
    end

    context 'from subaccount to crossteam subaccount' do
      let_it_be(:goal) { create(:goal, account: account) }
      let_it_be(:goal2) { create(:goal, account: account2) }

      let(:params) do
        {
          from_id: goal.id,
          from_type: 'Goal',
          to_id: goal2.id,
          to_type: 'Goal',
          service: 'standard',
          amount_in_cents: 1_00,
          process_on: Date.tomorrow
        }
      end

      it 'doesnt create the transfer with expected props' do
        expect { subject.create }.to_not raise_error
        expect(subject.errors).to eq [
             { error: 'could not be found', field: 'to_id' }
           ]
        expect(subject.obj.persisted?).to eq false
        expect(subject.obj.provider).to eq 'book'
      end
    end
  end
end
