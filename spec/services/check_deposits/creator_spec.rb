require 'rails_helper'

RSpec.describe CheckDeposits::Creator do
  let(:account) do
    create(
      :account,
      :with_limits,
      rolling_avg_available_amount_in_cents: 1200_00
    )
  end
  let!(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: [user.id], creator: user)
  end
  let(:bill_reserve) { create(:bill_reserve, account: account, creator: user) }
  let(:front_image) { { 'key' => 'check_front.jpg', 'type' => 'image/jpeg' } }
  let(:back_image) { { 'key' => 'check_back.jpg', 'type' => 'image/jpeg' } }
  let(:args) do
    {
      front_image_asset: front_image,
      back_image_asset: back_image,
      to_id: account.id,
      to_type: account.class.to_s,
      amount_in_cents: 10_000,
      memo: 'This is for a test',
      os_name: 'ios',
      os_version: '14',
      user: user
    }
  end

  let(:creator) { described_class.new(**args) }

  describe '#new' do
    it 'expects and accepts the arguments provided' do
      expect { creator }.to_not raise_error
      expect {
        described_class.new(**args.except(:user))
      }.to raise_error ArgumentError
    end
  end

  describe '#to_obj' do
    it 'returns the expected account for an account type' do
      expect(creator.to_obj).to eq account
    end

    it 'returns nil if the account isnt for the user' do
      user.account_ownerships.map(&:destroy)
      expect(creator.to_obj).to eq nil
    end

    it 'returns the goal if the to_type is a goal' do
      args[:to_id] = goal.id
      args[:to_type] = 'Goal'
      expect(creator.to_obj).to eq goal
    end

    it 'returns the bill reserve if the to_type is a bill reserve' do
      args[:to_id] = bill_reserve.id
      args[:to_type] = 'BillReserve'
      expect(creator.to_obj).to eq bill_reserve
    end

    it 'returns nil if the to_type is a goal that the user doesnt have access to' do
      goal.update(account: create(:account))
      args[:to_id] = goal.id
      args[:to_type] = 'Goal'
      expect(creator.to_obj).to eq nil
    end
  end

  describe '#handle_front_image' do
    it 'returns errors for an unsuccessful tp file upload' do
      expect(creator).to receive(:treasury_front_upload)
        .at_least(1)
        .times.and_return OpenStruct.new(data: { 'id' => nil })
      creator.handle_front_image
      expect(creator.errors).to eq [
           {
             front_image: 'encountered an error while uploading for submission'
           }
         ]
    end

    it 'sets the expected values if the uploaders are successful' do
      expect(creator).to receive(:treasury_front_upload)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    'success?' => true,
                    :data => {
                      'id' => '123'
                    }
                  )
      creator.handle_front_image
      expect(creator.errors).to eq []
      expect(creator.obj.front_image_file_name).to eq 'check_front.jpg'
      expect(creator.obj.front_tp_file_id).to eq '123'
    end
  end

  describe '#handle_back_image' do
    it 'returns errors for an unsuccessful tp file upload' do
      expect(creator).to receive(:treasury_back_upload)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    'success?' => true,
                    :data => {
                      'id' => nil
                    }
                  )
      creator.handle_back_image
      expect(creator.errors).to eq [
           { back_image: 'encountered an error while uploading for submission' }
         ]
    end

    it 'returns errors for an unsuccessful tp file request' do
      expect(creator).to receive(:treasury_back_upload)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    'success?' => false,
                    :data =>
                      "<html>\r\n<head><title>403 Forbidden</title></head>\r\n<body>\r\n<center><h1>403 Forbidden</h1></center>\r\n</body>\r\n</html>\r\n"
                  )
      creator.handle_back_image
      expect(creator.errors).to eq [
           { back_image: 'encountered an error while uploading for submission' }
         ]
    end

    it 'sets the expected values if the uploaders are successful' do
      expect(creator).to receive(:treasury_back_upload)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    'success?' => true,
                    :data => {
                      'id' => '123'
                    }
                  )
      creator.handle_back_image
      expect(creator.errors).to eq []
      expect(creator.obj.back_image_file_name).to eq 'check_back.jpg'
      expect(creator.obj.back_tp_file_id).to eq '123'
    end
  end

  describe '#build' do
    it 'returns an initialized check deposit object' do
      creator.build
      expect(creator.obj.class).to eq CheckDeposit
      expect(creator.obj.amount_in_cents).to eq args[:amount_in_cents]
      expect(creator.obj.memo).to eq args[:memo]
      expect(creator.obj.os_name).to eq args[:os_name]
      expect(creator.obj.os_version).to eq args[:os_version]
      expect(creator.obj.creator).to eq user
      expect(creator.obj.to).to eq account
    end
  end

  describe '#process' do
    before { Bank.all.update(mrdc: true) }

    it 'returns an error if the to obj is not eligible for mrdc' do
      account.bank_features.find_by(name: 'mrdc').disable!
      expect(creator.process).to eq nil
      expect(creator.obj.persisted?).to eq false
      expect(creator.errors).to eq [
           {
             to_id:
               'This account is not enrolled in mobile check deposit. Please try another account.'
           }
         ]
    end

    it 'returns an error if the check is over the limit' do
      account
        .limit_restrictions
        .where(limit_type: 'mrdc')
        .update_all(amount_in_cents: 10)
      expect(creator.process).to eq nil
      expect(creator.obj.persisted?).to eq false
      expect(creator.errors).to eq [
           {
             amount_in_cents:
               "Sorry, this is over your check deposit limit for #{Date.current.strftime('%m/%d/%Y')}."
           }
         ]
    end

    context 'after image processing' do
      before do
        expect(creator).to receive(:handle_front_image).and_return true
        expect(creator).to receive(:handle_back_image).and_return true
      end

      it 'deposits the check deposit if its persisted and records the id' do
        expect(creator.depositor).to receive(:process).and_return OpenStruct
                                       .new(
                                       data: {
                                         'id' => 'abc123',
                                         'status' => 'submitted'
                                       }
                                     )
        creator.process
        expect(creator.obj.tp_id).to eq 'abc123'
        expect(creator.obj.tp_status).to eq 'submitted'
        expect(creator.obj.submitted_at).to_not eq nil
      end

      it 'doesnt deposit the check deposit if it cant be saved' do
        creator.obj.amount_in_cents = nil
        expect(creator.depositor).to_not receive(:process)
        creator.process
        expect(creator.errors).to eq [{ 'amount_in_cents' => "can't be blank" }]
      end

      it 'returns the errors from TP if present and stores the metadata' do
        expect(creator.depositor).to receive(:process).and_return OpenStruct
                                       .new(
                                       data: {
                                         'id' => nil,
                                         'status' => 'error',
                                         'error' =>
                                           'front_image_file_id cannot be processed'
                                       }
                                     )
        creator.process
        expect(creator.obj.tp_id).to eq nil
        expect(creator.obj.submitted_at).to_not eq nil
        expect(
          creator.obj.tp_error
        ).to eq 'front_image_file_id cannot be processed'
        expect(creator.errors).to eq [
             { submittal: 'front_image_file_id cannot be processed' }
           ]
      end
    end
  end
end
