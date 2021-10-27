require 'rails_helper'

RSpec.describe Webhooks::TreasuryPrime do
  let(:event) { 'account.update' }
  let(:obj_id) { 'abc123' }
  let(:record) do
    create(:webhook_record, source: 'tp', params: { id: obj_id, event: event })
  end
  let(:subject) { described_class.new(record: record) }
  describe '#new' do
    it 'expects a record' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#obj_id' do
    it 'returns the expected value' do
      expect(subject.obj_id).to eq 'abc123'
    end
  end

  describe '#event' do
    it 'returns the expected value' do
      expect(subject.event).to eq event
    end
  end

  describe '#process' do
    context 'for unhandled events' do
      let(:event) { 'bleh' }
      it 'safely handles unhandled events' do
        expect { subject.process }.to_not raise_error
      end
    end

    context 'for account.update events' do
      let(:event) { 'account.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) do
          create(:account, tp_id: 'abc123', last_updated_at: 10.minutes.ago)
        end
        let(:obj_id) { obj.tp_id }

        it 'updates it' do
          expect(obj).to receive(:update_from_tp).with(async: true)
          expect(Account).to receive(:find_by).with(
            tp_id: 'abc123'
          ).and_return obj
          subject.process
        end
      end
    end

    context 'for ach.update events' do
      let(:event) { 'ach.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) { build(:transfer, tp_id: 'abc123') }
        let(:obj_id) { obj.tp_id }

        it 'updates it' do
          expect(obj).to receive(:update_from_tp)
          expect(Transfer).to receive(:find_by).with(
            tp_id: 'abc123'
          ).and_return obj
          subject.process
        end
      end
    end

    context 'for apply.account-application.update events' do
      let(:event) { 'apply.account-application.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) { build(:account_application, tp_id: 'abc123') }
        let(:obj_id) { obj.tp_id }

        it 'updates it' do
          expect(obj).to receive(:update_from_source)
          expect(AccountApplication).to receive(:find_by).with(
            tp_id: 'abc123'
          ).and_return obj
          subject.process
        end
      end
    end

    context 'for apply.account.update events' do
      let(:event) { 'apply.account.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) { build(:account, tp_id: 'abc123') }
        let(:obj_id) { obj.tp_id }

        it 'updates it' do
          expect(obj).to receive(:update_from_tp)
          expect(Account).to receive(:find_by).with(
            tp_id: 'abc123'
          ).and_return obj
          subject.process
        end
      end
    end

    context 'for counterparty.update events' do
      let(:event) { 'counterparty.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) { create(:counterparty) }
        let(:key) { obj.external_keys.last }
        let(:obj_id) { key.token }

        it 'updates it' do
          expect(obj).to receive(:update_from_tp)
          expect(ExternalKey).to receive(:find_by).with(
            token: obj_id
          ).and_return key
          subject.process
        end
      end
    end

    context 'for person.update events' do
      let(:event) { 'person.update' }

      context 'no found object' do
        it 'safely handles processing' do
          expect { subject.process }.to_not raise_error
        end
      end

      context 'a found object' do
        let(:obj) do
          build(:person_application, external_id: 'abc123', user: build(:user))
        end
        let(:obj_id) { 'abc123' }

        it 'updates it' do
          expect(obj.user).to receive(:update_from_tp)
          expect(PersonApplication).to receive(:find_by).with(
            external_id: 'abc123'
          ).and_return obj
          subject.process
        end
      end
    end
  end
end
