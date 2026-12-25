// External register: {{node.get_path()}}
{% if retime -%}


if (1) begin : external_retime_{{retime_index}}
    // Keep all hwif_out member drivers continuous, even when retimed.
    logic [{{req_width-1}}:0] req_q;
    logic req_is_wr_q;
{%- if has_sw_writable %}
    logic [{{data_width-1}}:0] wr_data_q;
    logic [{{data_width-1}}:0] wr_biten_q;
{%- endif %}

    assign {{prefix}}.req = req_q;
    assign {{prefix}}.req_is_wr = req_is_wr_q;
{%- if has_sw_writable %}
    assign {{prefix}}.wr_data = wr_data_q;
    assign {{prefix}}.wr_biten = wr_biten_q;
{%- endif %}

    always_ff {{get_always_ff_event(resetsignal)}} begin
        if({{get_resetsignal(resetsignal)}}) begin
            req_q <= '0;
            req_is_wr_q <= '0;
    {%- if has_sw_writable %}
            wr_data_q <= '0;
            wr_biten_q <= '0;
    {%- endif %}
        end else begin
    {%- if has_sw_readable and has_sw_writable %}
            req_q <= {{strb}};
    {%- elif has_sw_readable and not has_sw_writable %}
            req_q <= !decoded_req_is_wr ? {{strb}} : '0;
    {%- elif not has_sw_readable and has_sw_writable %}
            req_q <= decoded_req_is_wr ? {{strb}} : '0;
    {%- endif %}
            req_is_wr_q <= decoded_req_is_wr;
    {%- if has_sw_writable %}
            wr_data_q <= decoded_wr_data{{bslice}};
            wr_biten_q <= decoded_wr_biten{{bslice}};
    {%- endif %}
        end
    end
end


{%- else -%}


{%- if has_sw_readable and has_sw_writable -%}
assign {{prefix}}.req = {{strb}};
{%- elif has_sw_readable and not has_sw_writable %}
assign {{prefix}}.req = !decoded_req_is_wr ? {{strb}} : '0;
{%- elif not has_sw_readable and has_sw_writable %}
assign {{prefix}}.req = decoded_req_is_wr ? {{strb}} : '0;
{%- endif %}
assign {{prefix}}.req_is_wr = decoded_req_is_wr;
{%- if has_sw_writable %}
assign {{prefix}}.wr_data = decoded_wr_data{{bslice}};
assign {{prefix}}.wr_biten = decoded_wr_biten{{bslice}};
{%- endif %}


{%- endif %}
