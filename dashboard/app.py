"""Dashboard du datawarehouse hospitalier (lecture du socle SOC).

Reprend les questions métier du rapport Power BI (docs/Lot 4) :
âge moyen, médicaments les plus prescrits, chambres utilisées, médecins par spécialité
et durée des séjours, pour une période et une pathologie au choix.
"""

import re

import pandas as pd
import plotly.graph_objects as go
import streamlit as st

import data

BLUE, TEAL, GREY = "#2B6CB0", "#2C7A7B", "#9AA5B1"

st.set_page_config(page_title="Datawarehouse hospitalier", page_icon=":bar_chart:", layout="wide")

st.markdown(
    """
    <style>
      #MainMenu, footer, header [data-testid="stToolbar"] {visibility: hidden;}
      .block-container {padding-top: 2.2rem; max-width: 1280px;}
      h1 {font-weight: 650; letter-spacing: -0.5px; margin-bottom: 0;}
      .subtitle {color: #52606D; margin: 0.2rem 0 1.6rem 0; font-size: 1.02rem;}
      [data-testid="stMetric"] {background: #FFFFFF; border: 1px solid #E4E9EF; border-radius: 12px;
                                padding: 1rem 1.2rem; box-shadow: 0 1px 2px rgba(16,24,40,0.04);}
      [data-testid="stMetricLabel"] {color: #52606D;}
      [data-testid="stMetricValue"] {font-weight: 650; color: #1F2933;}
      .chart-title {font-weight: 600; color: #1F2933; margin: 1.4rem 0 0.1rem 0; font-size: 1.02rem;}
      .chart-sub {color: #7B8794; font-size: 0.85rem; margin-bottom: 0.2rem;}
    </style>
    """,
    unsafe_allow_html=True,
)


@st.cache_data(ttl=300, show_spinner="Lecture du socle...")
def load() -> dict[str, pd.DataFrame]:
    return data.load_frames()


def natural_key(value: str):
    return [int(p) if p.isdigit() else p for p in re.split(r"(\d+)", value)]


def style(fig: go.Figure, height: int = 330) -> go.Figure:
    fig.update_layout(
        height=height, margin=dict(l=0, r=10, t=10, b=0), plot_bgcolor="#FFFFFF", paper_bgcolor="#FFFFFF",
        font=dict(color="#323F4B", size=12), showlegend=False, hoverlabel=dict(bgcolor="#FFFFFF"),
    )
    fig.update_xaxes(showgrid=False, linecolor="#CBD2D9", ticks="outside", tickcolor="#CBD2D9")
    fig.update_yaxes(gridcolor="#EDF0F4", zeroline=False)
    return fig


def title(text: str, sub: str) -> None:
    st.markdown(f'<div class="chart-title">{text}</div><div class="chart-sub">{sub}</div>', unsafe_allow_html=True)


# ----------------------------------------------------------------------------- données
st.title("Datawarehouse hospitalier")
st.markdown('<p class="subtitle">Activité de l\'établissement, lue dans le socle du datawarehouse (couche SOC).</p>',
            unsafe_allow_html=True)

try:
    frames = load()
except Exception as error:
    st.error(f"Impossible de lire le datawarehouse : {error}")
    st.info("En mode local, lancez d'abord la pipeline depuis Airflow. Si elle est en cours, réessayez dans un instant.")
    st.stop()

cons, patients, staff = frames["consultations"], frames["patients"], frames["personnel"]
hosp, tret, rooms = frames["hospitalisations"], frames["traitements"], frames["chambres"]

# ----------------------------------------------------------------------------- filtres
day_min, day_max = cons["cons_strt_dttm"].min().date(), cons["cons_strt_dttm"].max().date()
pathologies = sorted(cons["path_dsc"].dropna().unique(), key=natural_key)

f1, f2, f3 = st.columns([2, 2, 1])
period = f1.date_input("Période de consultation", value=(day_min, day_max), min_value=day_min, max_value=day_max,
                       format="DD/MM/YYYY")
choice = f2.selectbox("Pathologie", ["Toutes les pathologies"] + pathologies)
f3.markdown("<div style='height:1.7rem'></div>", unsafe_allow_html=True)
if f3.button("Actualiser", width="stretch"):
    st.cache_data.clear()
    st.rerun()

start, end = (period[0], period[-1]) if isinstance(period, tuple) and len(period) else (day_min, day_max)
mask = (cons["cons_strt_dttm"].dt.date >= start) & (cons["cons_strt_dttm"].dt.date <= end)
if choice != "Toutes les pathologies":
    mask &= cons["path_dsc"] == choice
sel = cons[mask]

if sel.empty:
    st.warning("Aucune consultation pour cette sélection.")
    st.stop()

# ----------------------------------------------------------------------------- indicateurs
ages = sel.merge(patients, left_on="patn_id", right_on="part_id", how="left")
age_years = (ages["cons_strt_dttm"] - ages["birt_dt"]).dt.days / 365.25
sel_hosp = hosp[hosp["cons_id"].isin(sel["cons_id"])].copy()
sel_hosp["nuits"] = (sel_hosp["hosp_end_dttm"].dt.normalize() - sel_hosp["hosp_strt_dttm"].dt.normalize()).dt.days
used_rooms = sel_hosp["room_num"].nunique()

k1, k2, k3, k4, k5 = st.columns(5)
k1.metric("Consultations", f"{len(sel):,}".replace(",", " "))
k2.metric("Patients distincts", f"{sel['patn_id'].nunique():,}".replace(",", " "))
k3.metric("Âge moyen des patients", f"{age_years.mean():.1f} ans")
k4.metric("Hospitalisations", f"{len(sel_hosp):,}".replace(",", " "),
          f"{len(sel_hosp) / len(sel):.0%} des consultations", delta_color="off")
k5.metric("Chambres utilisées", f"{used_rooms:,}".replace(",", " "), f"sur {len(rooms):,}".replace(",", " "),
          delta_color="off")

# ----------------------------------------------------------------------------- graphiques
left, right = st.columns(2, gap="large")

with left:
    title("Consultations par jour", "Nombre de consultations sur la période sélectionnée")
    per_day = sel.groupby(sel["cons_strt_dttm"].dt.date).size().reset_index(name="n")
    fig = go.Figure(go.Scatter(x=per_day["cons_strt_dttm"], y=per_day["n"], mode="lines+markers",
                               line=dict(color=BLUE, width=2.5), marker=dict(size=6, color=BLUE),
                               fill="tozeroy", fillcolor="rgba(43,108,176,0.10)",
                               hovertemplate="%{x|%d/%m/%Y} : %{y} consultations<extra></extra>"))
    fig.update_xaxes(tickformat="%d/%m")
    st.plotly_chart(style(fig), width="stretch", config={"displayModeBar": False})

with right:
    title("Médicaments les plus prescrits", "Dix premiers, en quantité prescrite")
    top = (tret[tret["cons_id"].isin(sel["cons_id"])].groupby("medc_name")["medc_qty"].sum()
           .sort_values(ascending=False).head(10).iloc[::-1])
    fig = go.Figure(go.Bar(x=top.values, y=top.index, orientation="h", marker_color=BLUE,
                           hovertemplate="%{y} : %{x} unités<extra></extra>"))
    fig.update_xaxes(gridcolor="#EDF0F4", showgrid=True)
    fig.update_yaxes(showgrid=False)
    st.plotly_chart(style(fig), width="stretch", config={"displayModeBar": False})

left, right = st.columns(2, gap="large")

with left:
    title("Médecins ayant posé un diagnostic", "Part des médecins de chaque spécialité concernés par la sélection")
    total = staff.groupby("specialite").size()
    active = staff[staff["part_id"].isin(sel["stff_id"])].groupby("specialite").size().reindex(total.index, fill_value=0)
    share = (active / total * 100).sort_values()
    fig = go.Figure(go.Bar(x=share.values, y=share.index, orientation="h", marker_color=TEAL,
                           customdata=list(zip(active[share.index], total[share.index])),
                           hovertemplate="%{y} : %{x:.0f} % (%{customdata[0]} sur %{customdata[1]})<extra></extra>"))
    fig.update_xaxes(range=[0, 100], ticksuffix=" %", gridcolor="#EDF0F4", showgrid=True)
    fig.update_yaxes(showgrid=False)
    st.plotly_chart(style(fig), width="stretch", config={"displayModeBar": False})

with right:
    mean_stay = sel_hosp["nuits"].mean() if len(sel_hosp) else float("nan")
    title("Durée des séjours", f"Nombre de nuits par hospitalisation, séjour moyen : {mean_stay:.1f} nuits"
          if len(sel_hosp) else "Aucune hospitalisation pour cette sélection")
    nights = sel_hosp["nuits"].clip(upper=10).value_counts().sort_index()
    labels = [f"{int(n)}" if n < 10 else "10 et +" for n in nights.index]
    fig = go.Figure(go.Bar(x=labels, y=nights.values, marker_color=BLUE,
                           hovertemplate="%{x} nuit(s) : %{y} séjours<extra></extra>"))
    fig.update_yaxes(gridcolor="#EDF0F4", showgrid=True)
    st.plotly_chart(style(fig), width="stretch", config={"displayModeBar": False})

st.caption(f"Source : socle SOC du datawarehouse ({'Snowflake' if data.mode() == 'snowflake' else 'DuckDB local'}). "
           "Jeu de données synthétique à visée pédagogique.")
