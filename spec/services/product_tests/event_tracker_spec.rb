require 'rails_helper'

RSpec.describe ProductTests::EventTracker do
  let(:test_name) { 'free_puppies' }
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:event) { 'patted_pupper' }
  let(:data) { { event: event, pat_count: 30 } }
  let(:test) { create :product_test, :active, scope: scope, name: test_name }
  let(:scope) { 'account' }
  let(:participant) { account }
  let!(:assignment) do
    create :product_test_assignment,
           participant: participant,
           product_test: test
  end
  subject do
    described_class.new(
      product_test_name: test_name,
      event: event,
      user: user,
      data: data
    )
  end

  describe '#process' do
    context 'when interaction data is supplied' do
      let(:scope) { 'user' }
      let(:participant) { user }

      subject do
        described_class.new(
          product_test_name: test_name,
          event: event,
          user: user,
          interaction: 'soft pats',
          data: data
        )
      end

      it 'creates the expected event' do
        expect(subject.process).to be true
        expect(test.reload.product_test_events.first).to have_attributes(
          product_test: test,
          variant: assignment.variant,
          data: data.as_json,
          participant: user,
          interaction: 'soft pats',
          event: event
        )
      end
    end

    context 'an active user-level test the user is assigned to' do
      let(:scope) { 'user' }
      let(:participant) { user }

      it 'creates the expected event' do
        expect(subject.process).to be true
        expect(test.reload.product_test_events.first).to have_attributes(
          product_test: test,
          variant: assignment.variant,
          data: data.as_json,
          participant: user,
          interaction: nil,
          event: event
        )
      end
    end

    context 'an active account-level test' do
      let(:scope) { 'account' }
      let(:participant) { account }

      it 'creates the expected event' do
        expect(subject.process).to be true
        expect(test.reload.product_test_events.first).to have_attributes(
          product_test: test,
          variant: assignment.variant,
          data: data.as_json,
          interaction: nil,
          participant: account,
          event: event
        )
      end
    end

    context 'an inactive test the user is assigned to' do
      let(:test) do
        create :product_test, :expired, scope: :user, name: test_name
      end
      let(:participant) { user }

      it 'creates the expected event' do
        expect(subject.process).to be true
        expect(test.reload.product_test_events.first).to have_attributes(
          product_test: test,
          variant: assignment.variant,
          data: data.as_json,
          participant: user,
          interaction: nil,
          event: event
        )
      end
    end

    context 'a nonexistent test' do
      let(:test) { nil }
      let!(:assignment) { nil }

      it 'does not create an event' do
        expect(subject.process).to be false
        expect(ProductTestEvent.count).to eq 0
      end

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.by(1))
      end
    end

    context 'no event name' do
      let(:event) { nil }

      it 'does not create an event' do
        expect(subject.process).to be false
        expect(ProductTestEvent.count).to eq 0
      end

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.by(1))
      end
    end

    context 'a test the user isnt assigned to' do
      let!(:assignment) { nil }

      it 'does not create an event' do
        expect(subject.process).to be false
        expect(ProductTestEvent.count).to eq 0
      end

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.by(1))
      end
    end
  end
end
