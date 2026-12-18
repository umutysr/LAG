import numpy as np
from run_android_qa import enemy_tap_points


def test_detects_enemy_health_bar_and_maps_to_target_touch():
    image = np.zeros((1600, 720, 3), dtype=np.uint8)
    # OpenCV uses BGR; QA enemy bar is a red 54x7 strip below the top HUD.
    image[600:607, 280:334] = (25, 30, 220)
    points = enemy_tap_points(image)
    assert points == [(307, 688)]


def test_ignores_small_or_nonred_scene_marks():
    image = np.zeros((1600, 720, 3), dtype=np.uint8)
    image[600:607, 280:290] = (25, 30, 220)
    image[700:707, 420:474] = (220, 180, 40)
    assert enemy_tap_points(image) == []
