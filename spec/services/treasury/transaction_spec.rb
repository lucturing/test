require 'rails_helper'

RSpec.describe Treasury::Transaction do
  let(:tran) { described_class.new(id: '1234') }
  describe '#initialize' do
    it 'requires an id' do
      expect(tran.id).to_not eq nil
      expect { described_class.new }.to raise_error ArgumentError
      expect { tran }.not_to raise_error
    end
  end

  let(:expected_resource) { '/account/1234/transaction' }
  describe '#resource' do
    it 'returns an account id' do
      expect(tran.resource).to eq expected_resource
    end
  end

  describe '#retrieve' do
    let(:from) { 1.day.ago }
    let(:to) { Time.now.utc }
    it 'fails if no from date is passed' do
      expect { described_class.new.retrieve }.to raise_error ArgumentError
    end

    it 'asks the client for API data and returns that data' do
      url =
        "#{expected_resource}?page_size=#{100}&from_date=#{
          from.strftime('%Y-%m-%d')
        }&to_date=#{to.strftime('%Y-%m-%d')}"
      expect(tran.client).to receive(:get).with(
        resource: url
      ).and_return Treasury::Response.new(
                                                    OpenStruct.new(
                                                      status: 200,
                                                      body: {
                                                        data: [], page_next: nil
                                                      }.to_json
                                                    )
                                                  )
      tran.retrieve(from: from, to: to)
    end

    it 'returns the expected response when there is only 1 page of data' do
      expect(tran.client).to receive(:get).and_return Treasury::Response.new(
                                 OpenStruct.new(
                                   status: 200,
                                   body: {
                                     data: [{ 'id' => 'tp_1' }], page_next: nil
                                   }.to_json
                                 )
                               )
      expect(tran.retrieve(from: from, to: to)).to eq [{ 'id' => 'tp_1' }]
    end

    it 'returns the expected response when there are several pages of data' do
      url =
        "#{expected_resource}?page_size=#{100}&from_date=#{
          from.strftime('%Y-%m-%d')
        }&to_date=#{to.strftime('%Y-%m-%d')}"
      page_2_path = "/#{url}&page_cursor=tp_1"
      page_2_url = "https://api.treasuryprime.com#{page_2_path}"
      expect(tran.client).to receive(:get).with(
        resource: url
      ).and_return Treasury::Response.new(
                                                    OpenStruct.new(
                                                      status: 200,
                                                      body: {
                                                        data: [
                                                          { 'id' => 'tp_1' }
                                                        ],
                                                        page_next: page_2_url
                                                      }.to_json
                                                    )
                                                  )
      expect(tran.client).to receive(:get).with(
        resource: page_2_path
      ).and_return Treasury::Response.new(
                                                            OpenStruct.new(
                                                              status: 200,
                                                              body: {
                                                                data: [
                                                                  {
                                                                    'id' =>
                                                                      'tp_2'
                                                                  }
                                                                ],
                                                                page_next: nil
                                                              }.to_json
                                                            )
                                                          )
      expect(tran.retrieve(from: from, to: to)).to eq [
           { 'id' => 'tp_1' },
           { 'id' => 'tp_2' }
         ]
    end
  end
end
