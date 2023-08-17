require 'rails_helper'

RSpec.describe AccountApplications::Updaters::Tp::Default do
  let(:aa) { create(:account_application, :individual, tp_id: 'tp123') }

  let(:subject) { described_class.new(account_application: aa) }

  describe '#process' do
    it 'reenqueues the job if the TP response is not successful' do
      expect(subject).to receive(:response).and_return OpenStruct.new(
                                      'success?' => false
                                    )
      expect(AccountApplications::UpdaterJob).to receive_message_chain(
        :set,
        :perform_later
      ).with(id: aa.id)
      subject.process
    end

    it 'reenqueues the job if the response doesnt have response data with a status' do
      expect(subject).to receive(:response)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    'success?' => true,
                    :data => OpenStruct.new
                  )
      expect(AccountApplications::UpdaterJob).to receive_message_chain(
        :set,
        :perform_later
      ).with(id: aa.id)
      subject.process
    end

    context 'with a valid response' do
      it 'triggers the approved updater if approved' do
        data = OpenStruct.new(status: 'approved', account_id: 'aa_123')
        expect(subject).to receive(:response)
          .at_least(1)
          .times.and_return OpenStruct.new('success?' => true, :data => data)
        responder =
          AccountApplications::Updaters::Tp::Responders::Standard::Approved.new(
            account_application: aa,
            data: data
          )
        expect(responder).to receive(:process).and_return true
        expect(
          AccountApplications::Updaters::Tp::Responders::Standard::Approved
        ).to receive(:new).with(
          account_application: aa,
          data: data
        ).and_return responder
        subject.process
      end

      it 'triggers the rejected updater if rejected' do
        data = OpenStruct.new(status: 'rejected')
        expect(subject).to receive(:response)
          .at_least(1)
          .times.and_return OpenStruct.new('success?' => true, :data => data)
        responder =
          AccountApplications::Updaters::Tp::Responders::Standard::Rejected.new(
            account_application: aa,
            data: data
          )
        expect(responder).to receive(:process).and_return true
        expect(
          AccountApplications::Updaters::Tp::Responders::Standard::Rejected
        ).to receive(:new).with(
          account_application: aa,
          data: data
        ).and_return responder
        subject.process
      end

      it 'triggers the rejected updater if manual_review' do
        data = OpenStruct.new(status: 'manual_review')
        expect(subject).to receive(:response)
          .at_least(1)
          .times.and_return OpenStruct.new('success?' => true, :data => data)
        responder =
          AccountApplications::Updaters::Tp::Responders::Standard::ManualReview
            .new(account_application: aa, data: data)
        expect(responder).to receive(:process).and_return true
        expect(
          AccountApplications::Updaters::Tp::Responders::Standard::ManualReview
        ).to receive(:new).with(
          account_application: aa,
          data: data
        ).and_return responder
        subject.process
      end
    end
  end
end
