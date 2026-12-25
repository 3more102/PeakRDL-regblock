// External region: {{node.get_path()}}
{% if retime -%}


if (1) begin : external_retime_{{retime_index}}
    // Keep all hwif_out member drivers continuous, even when retimed.
    logic req_q;
    logic [{{addr_width-1}}:0] addr_q;
    logic req_is_wr_q;
    logic [{{data_width-1}}:0] wr_data_q;
    logic [{{data_width-1}}:0] wr_biten_q;

    assign {{prefix}}.req = req_q;
    assign {{prefix}}.addr = addr_q;
    assign {{prefix}}.req_is_wr = req_is_wr_q;
    assign {{prefix}}.wr_data = wr_data_q;
    assign {{prefix}}.wr_biten = wr_biten_q;

    always_ff {{get_always_ff_event(resetsignal)}} begin
        if({{get_resetsignal(resetsignal)}}) begin
            req_q <= '0;
            addr_q <= '0;
            req_is_wr_q <= '0;
            wr_data_q <= '0;
            wr_biten_q <= '0;
        end else begin
            req_q <= {{strb}};
            addr_q <= decoded_addr[{{addr_width-1}}:0];
            req_is_wr_q <= decoded_req_is_wr;
            wr_data_q <= decoded_wr_data;
            wr_biten_q <= decoded_wr_biten;
        end
    end
end


{%- else -%}


assign {{prefix}}.req = {{strb}};
assign {{prefix}}.addr = decoded_addr[{{addr_width-1}}:0];
assign {{prefix}}.req_is_wr = decoded_req_is_wr;
assign {{prefix}}.wr_data = decoded_wr_data;
assign {{prefix}}.wr_biten = decoded_wr_biten;


{%- endif %}
