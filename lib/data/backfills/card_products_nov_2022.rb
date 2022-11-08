[
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-10-14T17:02:24Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11hmk5h010qcnaz',
    'created_at' => '2022-10-14T17:02:24Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-10-14T17:02:17Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11hmk5gs10qcn9m',
    'created_at' => '2022-10-14T17:02:17Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-10-14T17:02:08Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11hmk5gg10qcn83',
    'created_at' => '2022-10-14T17:02:08Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-10-14T17:01:56Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11hmk5g410qcn2d',
    'created_at' => '2022-10-14T17:01:56Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-10-14T17:01:24Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11hmk5f410qcm8n',
    'created_at' => '2022-10-14T17:01:24Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2022-03-10T21:54:51Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11h2mwxbmhgjwc',
    'created_at' => '2022-03-10T21:54:51Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'physical',
    'card_front_image_file_id' => nil,
    'updated_at' => '2021-08-24T15:26:57Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11gja3y1cxgrhc',
    'created_at' => '2021-08-24T15:26:57Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  },
  {
    'card_back_image_file_id' => nil,
    'type' => 'virtual',
    'card_front_image_file_id' => nil,
    'updated_at' => '2021-08-24T15:25:52Z',
    'card_controls' => nil,
    'status' => 'active',
    'id' => 'cdpt_11gja3w0cxgphx',
    'created_at' => '2021-08-24T15:25:52Z',
    'card_auth_loop_endpoint_id' => nil,
    'userdata' => nil
  }
].map do |tp_cp|
  cp =
    CardProduct.create(
      external_id: tp_cp['id'],
      modality: CardProduct::VIRTUAL_KEY,
      status: 'active',
      bank_client: Vault::Client::TP_FBO_KEY
    )
end
