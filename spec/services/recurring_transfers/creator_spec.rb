require 'rails_helper'

RSpec.describe RecurringTransfers::Creator do
  let_it_be(:account) { create(:account, :with_limits) }
  let_it_be(:user) { account.users.first }
  let_it_be(:counterparty) { create(:counterparty, creator: user) }
  let_it_be(:goal) { create(:goal, creator: user, account: account) }
  let(:data) do
    {
      amount_in_cents: 10_000,
      frequency: 'semi_yearly',
      day_one: 1,
      month_one: 1,
      day_two: 1,
      month_two: 6,
      from_id: counterparty.id,
      from_type: counterparty.class.to_s,
      to_id: account.id,
      to_type: account.class.to_s,
      starts_at: 1.month.from_now.iso8601
    }
  end

  let(:creator) { described_class.new(user: user, data: data) }

  describe '#new' do
    it 'expects two arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: data) }.to_not raise_error
    end

    it 'instantiates a new recurring transfer with expected attributes' do
      creator = described_class.new(user: user, data: data)
      data.map do |key, value|
        expect(creator.recurring_transfer.send(key)).to eq value
      end
      expect(creator.recurring_transfer.creator_id).to eq user.id
    end

    it 'downcases the frequency name' do
      data[:frequency] = 'YEARLY'
      creator = described_class.new(user: user, data: data)
      expect(creator.recurring_transfer.frequency).to eq 'yearly'
    end
  end

  describe '#validate_frequency' do
    it 'returns errors if the from is a counterparty' do
      c = described_class.new(user: user, data: data.merge(frequency: 'daily'))
      expect { c.create }.to_not change(RecurringTransfer, :count)
      expect(c.errors).to eq [
           {
             field: 'frequency',
             error: 'You cant have a daily transfer with a linked account.'
           }
         ]
    end
  end

  describe '#validate_amount' do
    context 'external transfer' do
      let(:data) do
        {
          amount_in_cents: 1_000_001,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 1,
          day_two: 1,
          month_two: 6,
          from_id: counterparty.id,
          from_type: counterparty.class.to_s,
          to_id: account.id,
          to_type: account.class.to_s,
          starts_at: 1.month.from_now.iso8601
        }
      end

      it 'appends errors if the amount is over the limit' do
        date =
          RecurringSchedule
            .new(
              obj:
                RecurringTransfer.new(
                  frequency: data[:frequency],
                  day_one: data[:day_one],
                  month_one: data[:month_one],
                  day_two: data[:day_two],
                  month_two: data[:month_two],
                  starts_at: Date.parse(data[:starts_at])
                )
            )
            .list
            .first
        creator.validate_amount
        expect(creator.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 "This transfer will exceed your limit on #{date.strftime('%B %e')}. Either edit the amount or move it to another day."
             }
           ]
      end
    end

    context 'book transfer' do
      let(:data) do
        {
          amount_in_cents: 1_000_001,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 1,
          day_two: 1,
          month_two: 6,
          from_id: goal.id,
          from_type: goal.class.to_s,
          to_id: account.id,
          to_type: account.class.to_s,
          starts_at: 1.month.from_now.iso8601
        }
      end

      it 'doesnt append errors if the amount is over the limit' do
        creator.validate_amount
        expect(creator.errors).to eq []
      end
    end
  end

  describe '#validate_conflicts' do
    it 'appends errors to the errors collection if there are conflicts' do
      allow_any_instance_of(RecurringTransfer).to receive(
        :involved_account
      ).and_return account
      checker =
        Accounts::TransferConflictChecker.new(obj: RecurringTransfer.new(data))
      conflict_time = 1.day.from_now
      msg =
        "Because of your upcoming transfer on #{
          conflict_time.strftime('%B %e')
        } it exceeds your transfer limit. Either edit the amount or move it to another day."
      expect(checker).to receive(:conflicts)
        .at_least(2)
        .times
        .and_return([{ conflict_time => msg }])
      expect(Accounts::TransferConflictChecker).to receive(
        :new
      ).and_return checker
      creator.validate_conflicts
      expect(creator.errors).to eq [{ field: 'amount_in_cents', error: msg }]
    end

    it 'doesnt append errors if there are no conflicts' do
      creator.validate_conflicts
      expect(creator.errors).to eq []
    end
  end

  describe '#handle_instant_book_processing' do
    let(:data) do
      {
        amount_in_cents: 10_000,
        frequency: 'semi_yearly',
        day_one: 1,
        month_one: 1,
        day_two: 1,
        month_two: 6,
        from_id: account.id,
        from_type: account.class.to_s,
        to_id: goal.id,
        to_type: goal.class.to_s,
        starts_at: Time.now.utc.iso8601
      }
    end

    before do
      Timecop.freeze(1.month.from_now)
      allow_any_instance_of(Account).to receive(
        :available_balance
      ).and_return 10_000
      creator.create
    end

    after { Timecop.return }

    it 'returns without procesing if the recurring transfer isnt a book' do
      expect(creator.obj).to receive(:internal_book?).and_return false
      expect_any_instance_of(Transfers::Processor).to_not receive(:process)
      expect(creator.handle_instant_book_processing).to eq nil
    end

    it 'returns without doing anything if theres no first transfer for whatever reason' do
      expect(creator.obj.reload.transfers.count).to be > 0
      creator.obj.transfers.destroy_all
      expect_any_instance_of(Transfers::Processor).to_not receive(:process)
      expect(creator.handle_instant_book_processing).to eq nil
    end

    it 'calls the processor for the transfer if the transfer is processable now' do
      processor = Transfers::Processor.new(transfer: build(:transfer))
      expect_any_instance_of(Transfer).to receive(
        :can_process_now?
      ).and_return true
      expect(processor).to receive(:process)
      expect(Transfers::Processor).to receive(:new).with(
        transfer: creator.obj.transfers.first
      ).and_return processor
      creator.handle_instant_book_processing
    end

    it 'gracefully handles a failed transfer error' do
      processor = Transfers::Processor.new(transfer: build(:transfer))
      expect(processor).to receive(:process).and_raise FailedTransferError.new(
                                    'hi'
                                  )
      allow_any_instance_of(Transfer).to receive(
        :can_process_now?
      ).and_return true
      expect(Transfers::Processor).to receive(:new).with(
        transfer: creator.obj.transfers.first
      ).and_return processor

      expect { creator.handle_instant_book_processing }.to_not raise_error
      expect(creator.errors.last).to eq ({ field: 'from', error: 'hi' })
    end

    it 'gracefully handles an NSF transfer error' do
      processor = Transfers::Processor.new(transfer: build(:transfer))
      expect(processor).to receive(
        :process
      ).and_raise InsufficientGoalFundsError.new('hi')
      allow_any_instance_of(Transfer).to receive(
        :can_process_now?
      ).and_return true
      expect(Transfers::Processor).to receive(:new).with(
        transfer: creator.obj.transfers.first
      ).and_return processor
      expect { creator.handle_instant_book_processing }.to_not raise_error
      expect(creator.errors.last).to eq (
           { field: 'amountInCents', error: 'hi' }
         )
    end
  end

  describe '#create' do
    before do
      allow_any_instance_of(Account).to receive(:issue_cards).and_return true
    end

    describe 'card issuance' do
      context 'joint account' do
        before { account.update!(account_type: Account::JOINT_TYPE) }

        it 'calls to issue cards' do
          expect_any_instance_of(Account).to receive(:issue_cards) { true }
          creator.create
        end
      end

      context 'individual account' do
        before { account.update!(account_type: Account::INDIVIDUAL_TYPE) }

        it 'does not try to issue cards' do
          expect_any_instance_of(Account).to_not receive(:issue_cards)
          creator.create
        end
      end
    end

    context 'external transfer' do
      it 'validates the necessary fields' do
        expect(creator).to receive(:validate_from)
        expect(creator).to receive(:validate_to)
        expect(creator).to receive(:validate_schedule)
        expect(creator).to receive(:validate_amount)
        expect(creator).to receive(:validate_conflicts)
        creator.create
      end
    end

    context 'book transfer' do
      let(:data) do
        {
          amount_in_cents: 10_000,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 1,
          day_two: 1,
          month_two: 6,
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: goal.id,
          to_type: goal.class.to_s,
          starts_at: Time.now.utc.iso8601
        }
      end

      before do
        allow_any_instance_of(Account).to receive(
          :available_balance
        ).and_return 10_000
      end

      it 'validates the necessary fields' do
        expect(creator).to receive(:validate_from)
        expect(creator).to receive(:validate_to)
        expect(creator).to receive(:validate_schedule)
        expect(creator).to receive(:validate_amount)
        expect(creator).to_not receive(:validate_conflicts)
        creator.create
      end

      it 'instantly processes the first transfer if the starts_at is less than when created' do
        expect(creator).to receive(:handle_instant_book_processing)
        creator.create
      end

      it 'doesnt instantly process the first transfer if the starts_at is in the future' do
        data[:starts_at] = 5.days.from_now.iso8601
        expect(creator).to_not receive(:handle_instant_book_processing)
        creator.create
      end
    end

    it 'creates the recurring_transfer if there are no validation errors' do
      expect_any_instance_of(Account).to receive(:issue_cards).and_return true
      creator.create
      expect(creator.recurring_transfer.persisted?).to eq true
    end

    it 'doesnt create the recurring_transfer if there are validation errors' do
      creator.errors << { field: 'random', error: 'is not valid' }
      creator.create
      expect(creator.recurring_transfer.persisted?).to eq false
    end

    it 'appends model errors to the errors attr if present' do
      creator.recurring_transfer.creator_id = nil
      creator.create
      expect(creator.recurring_transfer.persisted?).to eq false
      expect(creator.errors).to match_array [
                    { field: 'creator_id', error: "can't be blank" }
                  ]
    end

    it 'triggers card issuing if created' do
      expect_any_instance_of(Account).to receive(:issue_cards).and_return true
      creator.create
    end

    it 'doesnt trigger card issuing if already issuedcreated' do
      expect_any_instance_of(Account).to receive(:cards_issued?).and_return true
      expect_any_instance_of(Account).to_not receive(:issue_cards)
      creator.create
    end

    it 'doesnt trigger card issuing if not persisted' do
      expect_any_instance_of(Account).to_not receive(:issue_cards)
      creator.errors << { field: 'random', error: 'is not valid' }
      creator.create
    end

    context 'with disbursements' do
      let(:data) do
        {
          amount_in_cents: 10_000,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 1,
          day_two: 1,
          month_two: 6,
          from_id: counterparty.id,
          from_type: counterparty.class.to_s,
          to_id: account.id,
          to_type: account.class.to_s,
          starts_at: 1.month.from_now.iso8601,
          disbursements: [
            { amount_in_cents: 5000, to_id: goal.id, to_type: goal.class.to_s }
          ]
        }
      end

      before do
        allow_any_instance_of(Account).to receive(:issue_cards).and_return true
      end
      it 'creates any expected disbursements for the recurring and the subsequent first transfer' do
        expect { creator.create }.to change(Disbursement, :count).by(2)
        obj = creator.obj

        expect(obj.transfers.count).to eq 1
        transfer = obj.transfers.first
        expect(transfer.disbursements.count).to eq 1
        disb = transfer.disbursements.last
        expect(disb.effects.first['amount_in_cents']).to eq 5000
        expect(disb.effects.first['to_id']).to eq goal.id
        expect(disb.effects.first['to_type']).to eq goal.class.to_s

        expect(
          obj.disbursements.last.effects.first['amount_in_cents']
        ).to eq 5000
        expect(obj.disbursements.last.effects.first['to_id']).to eq goal.id
        expect(obj.disbursements.last.effects.first['to_type']).to eq goal.class
             .to_s
      end
    end
  end

  describe '#validate_amount' do
    it 'returns an error if the amount is nil' do
      data[:amount_in_cents] = nil
      creator = described_class.new(user: user, data: data)
      creator.validate_amount
      expect(creator.errors).to eq [
           { field: 'amount_in_cents', error: "can't be nil" }
         ]
    end

    it 'returns an error if the amount is 0' do
      data[:amount_in_cents] = 0
      creator = described_class.new(user: user, data: data)
      creator.validate_amount
      expect(creator.errors).to eq [
           { field: 'amount_in_cents', error: "can't be zero" }
         ]
    end

    it 'returns an error if the amount is negative' do
      data[:amount_in_cents] = -10_000
      creator = described_class.new(user: user, data: data)
      creator.validate_amount
      expect(creator.errors).to eq [
           { field: 'amount_in_cents', error: 'must be a positive integer' }
         ]
    end
  end

  describe '#validate_from' do
    it 'returns an error if the from_type isnt valid' do
      data[:from_type] = 'CheckDeposit'
      creator = described_class.new(user: user, data: data)
      creator.validate_from
      expect(creator.errors).to eq [
           { field: 'from_type', error: 'is not valid for transfers' }
         ]
    end

    RecurringTransfer::VALID_RELATIONSHIP_CLASSES.map do |klass|
      it "doesnt return a type error for #{klass}" do
        allow_any_instance_of(RecurringTransfer).to receive(
          :involved_account
        ).and_return account
        data[:from_type] = klass
        creator = described_class.new(user: user, data: data)
        creator.validate_from
        expect(
          creator.errors.include?(
            { field: 'from_type', error: 'is not valid for transfers' }
          )
        ).to eq false
      end
    end

    it 'returns an error if the expected object is found or permissable' do
      expect(user).to receive(:counterparties).and_return Counterparty.none
      creator.validate_from
      expect(creator.errors).to eq [
           { field: 'from_id', error: 'could not be found' }
         ]
    end
  end

  describe '#validate_to' do
    it 'returns an error if the to_type isnt valid' do
      allow_any_instance_of(RecurringTransfer).to receive(
        :involved_account
      ).and_return account
      data[:to_type] = 'CheckDeposit'
      creator = described_class.new(user: user, data: data)
      creator.validate_to
      expect(creator.errors).to eq [
           { field: 'to_type', error: 'is not valid for transfers' }
         ]
    end

    RecurringTransfer::VALID_RELATIONSHIP_CLASSES.map do |klass|
      it "doesnt return a type error for #{klass}" do
        allow_any_instance_of(RecurringTransfer).to receive(
          :involved_account
        ).and_return account
        data[:to_type] = klass
        creator = described_class.new(user: user, data: data)
        creator.validate_to
        expect(
          creator.errors.include?(
            { field: 'to_type', error: 'is not valid for transfers' }
          )
        ).to eq false
      end
    end

    it 'returns an error if the expected object is not found or permissable' do
      expect(user).to receive(:accounts).at_least(1).time.and_return Account
                    .none
      creator.validate_to
      expect(creator.errors).to eq [
           { field: 'to_id', error: 'could not be found' }
         ]
    end
  end

  describe '#obj_for_type' do
    let(:creator) { described_class.new(user: user, data: data) }

    it 'expects a type and an id' do
      expect { creator.obj_for_type }.to raise_error ArgumentError
      expect {
        creator.obj_for_type(type: account.class.to_s)
      }.to raise_error ArgumentError
      expect {
        creator.obj_for_type(type: account.class.to_s, id: account.id)
      }.to_not raise_error
    end

    it 'returns nil if the type isnt valid' do
      expect(creator.obj_for_type(type: 'Woah', id: 123)).to eq nil
    end

    context 'accounts' do
      it 'returns a users account' do
        expect(
          creator.obj_for_type(type: account.class.to_s, id: account.id)
        ).to eq account
      end

      it 'returns nil if the user doesnt have access to the account' do
        expect(user).to receive(:accounts).at_least(1).time.and_return Account
                      .none
        expect(
          creator.obj_for_type(type: account.class.to_s, id: account.id)
        ).to eq nil
      end
    end

    context 'counterparties' do
      it 'returns a users counterparty' do
        expect(
          creator.obj_for_type(
            type: counterparty.class.to_s,
            id: counterparty.id
          )
        ).to eq counterparty
      end

      it 'returns nil if the user doesnt have access to the counterparty' do
        expect(user).to receive(:counterparties).and_return Counterparty.none
        expect(
          creator.obj_for_type(
            type: counterparty.class.to_s,
            id: counterparty.id
          )
        ).to eq nil
      end
    end

    context 'goals' do
      it 'returns a users goal' do
        expect(
          creator.obj_for_type(type: goal.class.to_s, id: goal.id)
        ).to eq goal
      end

      it 'returns nil if the user doesnt have access to the goal' do
        expect(user).to receive(:goals).and_return Goal.none
        expect(
          creator.obj_for_type(type: goal.class.to_s, id: goal.id)
        ).to eq nil
      end
    end
  end

  describe '#validate_schedule' do
    %w[weekly every_other_week].map do |freq|
      context "#{freq} recurring_transfer day range" do
        let(:data) do
          {
            amount_in_cents: 10_000,
            frequency: freq,
            day_one: 1,
            from: counterparty,
            to: account
          }
        end

        it 'records an error if the day is above range' do
          data[:day_one] = 8
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'returns an error if the day_one is nil' do
          data[:day_one] = nil
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be present' }
             ]
        end

        it 'doesnt raise an error if day_one is 5' do
          data[:day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq []
        end

        it 'returns an error if the frequency is nil' do
          data[:frequency] = nil
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'frequency', error: 'must be present' }
             ]
        end
      end
    end

    %w[monthly semi_monthly yearly semi_yearly].map do |freq|
      context "#{freq} recurring_transfer day range" do
        let(:data) do
          {
            amount_in_cents: 10_000,
            frequency: freq,
            day_one: 1,
            month_one: 1,
            day_two: 15,
            month_two: 6,
            from: counterparty,
            to: account
          }
        end

        it 'records an error if the day is above range' do
          data[:day_one] = 32
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'doesnt raise an error if day_one is 5' do
          data[:day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq []
        end
      end
    end

    context 'semi_monthly recurring_transfer' do
      let(:data) do
        {
          amount_in_cents: 10_000,
          frequency: 'semi_monthly',
          day_one: 1,
          from: counterparty,
          to: account
        }
      end

      it 'records an error if day_two is out of bounds' do
        data[:day_two] = nil
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be present' }]
        data[:day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 5
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end

    context 'semi_yearly recurring_transfer' do
      let(:data) do
        {
          amount_in_cents: 10_000,
          frequency: 'semi_yearly',
          day_one: 1,
          from: counterparty,
          to: account
        }
      end

      it 'records an error if day_two is out of bounds' do
        data[:day_two] = nil
        data[:month_one] = 1
        data[:month_two] = 6
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be present' }]
        data[:day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 5

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end

      it 'records an error if month_one is out of bounds' do
        data[:month_one] = nil
        data[:month_two] = 6
        data[:day_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be present' }]
        data[:month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end

      it 'records an error if month_two is out of bounds' do
        data[:month_two] = nil
        data[:day_two] = 1
        data[:month_one] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be present' }]
        data[:month_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be between 1 and 12' }]
        data[:month_two] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be between 1 and 12' }]
        data[:month_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end

    context 'yearly recurring_transfer' do
      let(:data) do
        {
          amount_in_cents: 10_000,
          frequency: 'yearly',
          day_one: 1,
          from: counterparty,
          to: account
        }
      end

      it 'records an error if month_one is out of bounds' do
        data[:month_one] = nil
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be present' }]
        data[:month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end
  end
end
